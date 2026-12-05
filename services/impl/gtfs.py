
from os import path, rename, remove
from dataclasses import dataclass
from datetime import datetime, timedelta
from zipfile import ZipFile
from shutil import rmtree

import csv
import requests

from database import Database

from models.block import Block
from models.context import Context
from models.date import Date
from models.daterange import DateRange
from models.download import DownloadTrigger
from models.service import Service, ServiceException
from models.sheet import Sheet
from models.time import Time

import repositories
import services
import settings

@dataclass(slots=True)
class GTFSService:
    
    database: Database
    
    def load(self, context: Context, trigger: DownloadTrigger, force_download=False, update_db=False):
        '''Loads the GTFS for the given context into memory'''
        if not context.config.gtfs_enabled:
            return
        
        context.system.gtfs_downloaded = path.exists(f'data/gtfs/{context.system_id}')
        if not context.system.gtfs_downloaded:
            trigger = DownloadTrigger.MISSING
        if not context.system.gtfs_downloaded or force_download:
            self.download(context)
            update_db = True
        
        exceptions = read_csv(context, 'calendar_dates', lambda r: ServiceException.from_csv(r, context))
        service_exceptions = {}
        for exception in exceptions:
            service_exceptions.setdefault(exception.service_id, []).append(exception)
        
        try:
            feed_info = read_csv(context, 'feed_info', lambda r: r)[0]
            start_date = Date.parse(feed_info['feed_start_date'], context.config.timezone, '%Y%m%d')
            end_date = Date.parse(feed_info['feed_end_date'], context.config.timezone, '%Y%m%d')
            feed_date_range = DateRange(start_date, end_date)
        except:
            feed_date_range = None
        
        try:
            calendar_services = read_csv(context, 'calendar', lambda r: Service.from_csv(r, context, service_exceptions, feed_date_range))
            calendar_service_ids = {s.id for s in calendar_services}
            missing_service_ids = {s for s in service_exceptions.keys() if s not in calendar_service_ids}
            for missing_id in missing_service_ids:
                exceptions = service_exceptions[missing_id]
                calendar_services.append(Service.combine(context, missing_id, exceptions))
        except:
            calendar_services = [Service.combine(context, service_id, exceptions) for (service_id, exceptions) in service_exceptions.items()]
        
        gtfs_cutoff = context.config.gtfs_cutoff
        if gtfs_cutoff:
            cutoff_date = Date.parse(gtfs_cutoff, context.config.timezone)
            if cutoff_date > context.today:
                calendar_services = [s for s in calendar_services if s.schedule.date_range.start <= cutoff_date]
                filter_service_ids = {s.id for s in calendar_services}
            else:
                filter_service_ids = set()
        else:
            filter_service_ids = set()
        
        if update_db:
            self.update_database(context, trigger, filter_service_ids)
        
        services.log.info(f'Loading GTFS data for {context}')
        
        context.system.services = {s.id: s for s in calendar_services}
        context.system.sheets = combine_sheets(context, calendar_services)
        
        stops = repositories.stop.find_all(context)
        context.system.stops = {s.id: s for s in stops}
        context.system.stops_by_number = {s.number: s for s in stops}
        
        trips = repositories.trip.find_all(context)
        context.system.trips = {t.id: t for t in trips}
        
        routes = repositories.route.find_all(context)
        context.system.routes = {r.id: r for r in routes}
        context.system.routes_by_number = {r.number: r for r in routes}
        
        if context.config.enable_blocks:
            block_trips = {}
            for trip in trips:
                block_id = trip.block_id
                if context.config.trim_block_prefixes:
                    for prefix in context.config.trim_block_prefixes:
                        if block_id.startswith(prefix):
                            block_id = block_id[len(prefix):]
                            break
                block_trips.setdefault(trip.block_id, []).append(trip)
            context.system.blocks = {id: Block(context.agency, context.system, id, trips) for id, trips in block_trips.items()}
        
        context.system.gtfs_loaded = True
        context.system.reset_caches()
    
    def download(self, context: Context):
        '''Downloads the GTFS for the given system'''
        services.log.info(f'Downloading GTFS data for {context}')
        
        data_zip_path = f'data/gtfs/{context.system_id}.zip'
        data_path = f'data/gtfs/{context.system_id}'
        
        if path.exists(data_zip_path):
            if settings.current.enable_gtfs_backups:
                formatted_date = datetime.now().strftime('%Y-%m-%d')
                archives_path = f'archives/gtfs/{context.system_id}_{formatted_date}.zip'
                rename(data_zip_path, archives_path)
            else:
                remove(data_zip_path)
            context.system.gtfs_downloaded = False
        with requests.get(context.config.format_gtfs_url(), stream=True) as r:
            with open(data_zip_path, 'wb') as f:
                for chunk in r.iter_content(128):
                    f.write(chunk)
        if path.exists(data_path):
            rmtree(data_path)
        with ZipFile(data_zip_path) as zip:
            zip.extractall(data_path)
        context.system.gtfs_downloaded = True
    
    def update_database(self, context: Context, trigger: DownloadTrigger, filter_service_ids: set[str]):
        '''Updates cached GTFS data for the given system'''
        services.log.info(f'Updating database with GTFS data for {context}')
        
        repositories.departure.delete_all(context)
        repositories.trip.delete_all(context)
        repositories.stop.delete_all(context)
        repositories.route.delete_all(context)
        repositories.point.delete_all(context)
        
        timezone = settings.current.province.default_timezone
        date = Date.today(timezone)
        time = Time.now(timezone)
        
        download_id = repositories.download.create(context, date, time, trigger)
        
        apply_csv(download_id, context, 'routes', repositories.route.create)
        apply_csv(download_id, context, 'stops', repositories.stop.create)
        if filter_service_ids:
            filtered_rows = apply_csv(download_id, context, 'trips', repositories.trip.create, filter=lambda r: r['service_id'] in filter_service_ids)
            filtered_trip_ids = {r['trip_id'] for r in filtered_rows}
            apply_csv(download_id, context, 'stop_times', repositories.departure.create, filter=lambda r: r['trip_id'] in filtered_trip_ids)
        else:
            apply_csv(download_id, context, 'trips', repositories.trip.create)
            apply_csv(download_id, context, 'stop_times', repositories.departure.create)
        apply_csv(download_id, context, 'shapes', repositories.point.create)
        
        self.database.commit()
    
    def validate(self, context: Context):
        '''Checks that the GTFS for the given context is up-to-date'''
        if not context.config.gtfs_enabled:
            return True
        if not context.system.gtfs_downloaded:
            return False
        end_dates = [s.schedule.date_range.end for s in context.system.get_services()]
        if end_dates:
            return context.today < max(end_dates) - timedelta(days=7)
        return True

def read_csv(context: Context, name, initializer):
    '''Opens a CSV file and applies an initializer to each row'''
    with open(f'./data/gtfs/{context.system_id}/{name}.txt', 'r', encoding='utf-8-sig') as file:
        reader = csv.reader(file)
        columns = next(reader)
        return [initializer(dict(zip(columns, row))) for row in reader]

def apply_csv(download_id: int, context: Context, name, function, filter=None):
    '''Opens a CSV file and applies a function to each row'''
    with open(f'./data/gtfs/{context.system_id}/{name}.txt', 'r', encoding='utf-8-sig') as file:
        reader = csv.reader(file)
        columns = next(reader)
        filtered_rows = []
        for row in reader:
            data = dict(zip(columns, row))
            if not filter or filter(data):
                function(download_id, context, data)
                if filter:
                    filtered_rows.append(data)
        return filtered_rows

def combine_sheets(context: Context, services: list[Service]):
    '''Returns a list of sheets made from services with overlapping start/end dates'''
    if not services:
        return []
    all_date_ranges = {s.schedule.date_range for s in services}
    start_dates = {r.start for r in all_date_ranges}
    end_dates = {r.end for r in all_date_ranges}
    all_start_dates = start_dates.union({d.next() for d in end_dates})
    all_end_dates = end_dates.union({d.previous() for d in start_dates})
    dates = list(all_start_dates) + list(all_end_dates)
    sorted_dates = sorted(dates)[1:-1]
    i = iter(sorted_dates)
    
    sheets: list[Sheet] = []
    previous_date_range_services = set()
    for (start_date, end_date) in zip(i, i):
        date_range = DateRange(start_date, end_date)
        date_range_services = {s for s in services if s.schedule.date_range.overlaps(date_range)}
        if not date_range_services:
            continue
        if sheets:
            previous_sheet = sheets[-1]
            if previous_date_range_services.issubset(date_range_services) or date_range_services.issubset(previous_date_range_services):
                date_range = DateRange.combine([previous_sheet.schedule.date_range, date_range])
                new_services = {s for s in services if s.schedule.date_range.overlaps(date_range)}
                sheets[-1] = Sheet(context.system, new_services, date_range)
            else:
                sheets.append(Sheet(context.system, date_range_services, date_range))
        else:
            sheets.append(Sheet(context.system, date_range_services, date_range))
        previous_date_range_services = date_range_services
    final_sheets = []
    for sheet in sheets:
        if final_sheets:
            previous_sheet = final_sheets[-1]
            if len(previous_sheet.schedule.date_range) <= 7 or len(sheet.schedule.date_range) <= 7:
                date_range = DateRange.combine([previous_sheet.schedule.date_range, sheet.schedule.date_range])
                combined_services = previous_sheet.services.union(sheet.services)
                final_sheets[-1] = Sheet(context.system, combined_services, date_range)
            else:
                final_sheets.append(sheet)
        else:
            final_sheets.append(sheet)
    return final_sheets
