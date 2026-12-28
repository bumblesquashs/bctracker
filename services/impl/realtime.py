
from os import path, rename, remove
from dataclasses import dataclass
from datetime import datetime

import json
import requests

import google.transit.gtfs_realtime_pb2 as protobuf

from database import Database

from models.context import Context
from models.timestamp import Timestamp

import repositories
import services
import settings

@dataclass(slots=True)
class RealtimeService:
    
    database: Database
    last_updated: Timestamp | None = None
    
    def update(self, context: Context, force: bool = False):
        '''Downloads realtime data for the given context and stores it in the database'''
        if not context.config.realtime_enabled:
            return
        if context.config.realtime_update_frequency and not force:
            time = context.now
            if time.minute % context.config.realtime_update_frequency != 0:
                return
        data_path = f'data/realtime/{context.system_id}.bin'
        
        if path.exists(data_path):
            if settings.current.enable_realtime_backups:
                formatted_date = datetime.now().strftime('%Y-%m-%d-%H:%M')
                archives_path = f'archives/realtime/{context.system_id}_{formatted_date}.bin'
                rename(data_path, archives_path)
            else:
                remove(data_path)
        repositories.position.delete_all(context)
        
        if context.config.realtime_ais and settings.current.ais_path:
            with open(f'{settings.current.ais_path}/{context.agency_id}.json', 'r') as file:
                ais_data = json.load(file)
            for (vehicle_id, data) in ais_data.items():
                try:
                    repositories.position.create_ais(context, vehicle_id, data)
                except Exception as e:
                    services.log.error(f'Failed to save vehicle position for {vehicle_id} in {context}: {e}')
        
        if context.config.realtime_url:
            data = protobuf.FeedMessage()
            headers = {'User-Agent': 'BCTracker'}
            with requests.get(context.config.format_realtime_url(), headers=headers, timeout=10) as r:
                if settings.current.enable_realtime_backups:
                    with open(data_path, 'wb') as f:
                        f.write(r.content)
                data.ParseFromString(r.content)
            for index, entity in enumerate(data.entity):
                vehicle = entity.vehicle
                try:
                    if vehicle.vehicle.HasField('label'):
                        vehicle_id = vehicle.vehicle.label.lstrip('0')
                    else:
                        vehicle_id = vehicle.vehicle.id.lstrip('0')
                    vehicle_name_length = context.config.vehicle_name_length
                    if vehicle_name_length and len(vehicle_id) > vehicle_name_length:
                        vehicle_id = vehicle_id[-vehicle_name_length:].lstrip('0')
                    if vehicle_id == '':
                        vehicle_id = '0'
                except:
                    vehicle_id = str(-(index + 1))
                
                # Workaround for issue where buses incorrectly report as 9337, causing a bunch of "transfers" with the real 9337
                if context.agency_id == 'bc-transit' and vehicle_id == '9337' and context.system_id != 'south-okanagan':
                    continue
                
                try:
                    repositories.position.create_gtfs(context, vehicle_id, vehicle)
                except Exception as e:
                    services.log.error(f'Failed to save vehicle position for {vehicle_id} in {context}: {e}')
        
        timezone = settings.current.province.default_timezone
        self.last_updated = Timestamp.now(timezone, accurate_seconds=False)
        context.system.last_updated = context.timestamp
    
    def update_records(self):
        '''Updates records in the database based on the current positions in the database'''
        for position in repositories.position.find_all():
            try:
                context = position.context
                vehicle = position.vehicle
                if not vehicle.is_known:
                    continue
                if position.timestamp:
                    date = position.timestamp.date
                    time = position.timestamp.time
                else:
                    date = context.today
                    time = context.now
                
                if position.start_date and position.start_date != date:
                    relative_date = date
                    date = position.start_date
                    while relative_date > date:
                        relative_date = relative_date.previous()
                        time.hour += 24
                    while relative_date < date:
                        relative_date = relative_date.next()
                        time.hour -= 24
                
                allocation = repositories.allocation.find_active(context.without_system(), vehicle.id)
                if allocation:
                    if allocation.context == context:
                        repositories.allocation.set_last_seen(allocation.id, date, position)
                        allocation_id = allocation.id
                        first_record = allocation.first_record
                        last_record = allocation.last_record
                    else:
                        repositories.allocation.set_inactive(allocation.id)
                        repositories.assignment.delete_all(allocation_id=allocation.id)
                        allocation_id = repositories.allocation.create(context, vehicle.id, date, position)
                        repositories.transfer.create(date, allocation.id, allocation_id)
                        first_record = None
                        last_record = None
                else:
                    allocation_id = repositories.allocation.create(context, vehicle.id, date, position)
                    first_record = None
                    last_record = None
                
                if context.config.enable_blocks:
                    if position.trip and position.block_id and position.block:
                        assignment = repositories.assignment.find(position.block_id, allocation_id, date)
                        if not assignment or assignment.allocation_id != allocation_id:
                            repositories.assignment.delete_all(block_id=position.block_id)
                            repositories.assignment.delete_all(allocation_id=allocation_id)
                            repositories.assignment.create(position.block_id, allocation_id, date)
                        
                        if last_record and last_record.date == date and last_record.block_id == position.block_id:
                            record_id = last_record.id
                            repositories.record.update(last_record.id, time)
                            trip_ids = repositories.record.find_trip_ids(last_record.id)
                            if position.trip_id not in trip_ids:
                                repositories.record.create_trip(last_record.id, position.trip_id)
                        else:
                            record_id = repositories.record.create(allocation_id, date, position.block, time, position.trip_id)
                        
                        if not first_record:
                            repositories.allocation.set_first_record(allocation_id, record_id)
                        if not last_record or last_record.id != record_id:
                            repositories.allocation.set_last_record(allocation_id, record_id)
                elif position.trip:
                    trip = position.trip
                    if last_record and last_record.date == date:
                        record_id = last_record.id
                        trip_ids = repositories.record.find_trip_ids(last_record.id)
                        if position.trip_id in trip_ids:
                            repositories.record.update(last_record.id, time)
                        else:
                            repositories.record.merge(last_record, trip, time)
                            repositories.record.create_trip(last_record.id, position.trip_id)
                    else:
                        record_id = repositories.record.create_from_trip(allocation_id, date, trip, time)
                    
                    if not first_record:
                        repositories.allocation.set_first_record(allocation_id, record_id)
                    if not last_record or last_record.id != record_id:
                        repositories.allocation.set_last_record(allocation_id, record_id)
            except Exception as e:
                services.log.error(f'Failed to update records: {e}')
        self.database.commit()
    
    def get_last_updated(self):
        '''Returns the timestamp that realtime data was last updated'''
        return self.last_updated
    
    def validate(self, context: Context):
        '''Checks that the realtime data for the given context aligns with the current GTFS for that system'''
        if not context.config.realtime_enabled:
            return True
        positions = repositories.position.find_all(context)
        if not positions:
            return True
        invalid_count = 0
        for position in positions:
            trip_id = position.trip_id
            if not trip_id:
                continue
            if not position.trip:
                trip_id_sections = trip_id.split(':')
                if len(trip_id_sections) == 3:
                    block_id = trip_id_sections[2]
                    if not context.system.get_block(block_id):
                        invalid_count += 1
                else:
                    invalid_count += 1
        if context.config.invalid_realtime_percentage:
            if len(positions) >= context.config.max_invalid_positions:
                return (invalid_count / len(positions)) < context.config.invalid_realtime_percentage
            return True
        return invalid_count <= context.config.max_invalid_positions
