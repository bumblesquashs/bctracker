
from __future__ import annotations
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from models.system import System

from dataclasses import dataclass

from models.adherence import Adherence
from models.date import Date
from models.occupancy import Occupancy
from models.row import Row
from models.timestamp import Timestamp
from models.vehicle import Vehicle

import helpers
import repositories

@dataclass(slots=True)
class Position:
    '''Current information about a vehicle's coordinates, trip, and stop'''
    
    system: System
    vehicle: Vehicle
    trip_id: str | None = None
    stop_id: str | None = None
    block_id: str | None = None
    route_id: str | None = None
    sequence: int | None = None
    lat: float | None = None
    lon: float | None = None
    bearing: float | None = None
    speed: float | None = None
    adherence: Adherence | None = None
    occupancy: Occupancy | None = None
    timestamp: Timestamp | None = None
    start_date: Date | None = None
    source: str | None = None
    offline: bool = False
    
    @classmethod
    def from_db(cls, row: Row):
        '''Returns a position initialized from the given database row'''
        context = row.context()
        adherence_value = row['adherence']
        layover = row['layover'] == 1
        if adherence_value is None:
            adherence = None
        else:
            adherence = Adherence(adherence_value, layover)
        try:
            start_date = Date.parse(row['start_date'], context.config.timezone)
        except:
            start_date = None
        return cls(
            system=context.system,
            vehicle=context.find_vehicle(row['vehicle_id']),
            trip_id = row['trip_id'],
            stop_id = row['stop_id'],
            block_id = row['block_id'],
            route_id = row['route_id'],
            sequence = row['sequence'],
            lat = row['lat'],
            lon = row['lon'],
            bearing = row['bearing'],
            speed = row['speed'],
            adherence=adherence,
            occupancy=Occupancy.from_db(row['occupancy']),
            timestamp=Timestamp.parse(row['timestamp'], context.config.timezone),
            start_date=start_date,
            source = row['source'],
        )
    
    @property
    def context(self):
        '''The context for this position'''
        return self.system.context
    
    @property
    def has_location(self):
        '''Checks if this position has non-null coordinates'''
        return self.lat is not None and self.lon is not None
    
    @property
    def trip(self):
        '''Returns the trip associated with this position'''
        if self.trip_id:
            return self.system.get_trip(self.trip_id)
        return None
    
    @property
    def stop(self):
        '''Returns the stop associated with this position'''
        if self.stop_id:
            return self.system.get_stop(stop_id=self.stop_id)
        return None
    
    @property
    def block(self):
        '''Returns the block associated with this position'''
        if self.block_id:
            return self.system.get_block(self.block_id)
        return None
    
    @property
    def route(self):
        '''Returns the route associated with this position'''
        if self.route_id:
            return self.system.get_route(route_id=self.route_id)
        return None
    
    @property
    def colour(self):
        '''Returns the route colour associated with this position'''
        route = self.route
        if route:
            return route.colour
        config = self.context.config
        if not self.offline and self.source == 'ais' and config.ais_colour:
            return config.ais_colour
        return '989898'
    
    @property
    def text_colour(self):
        '''Returns the route text colour associated with this position'''
        route = self.route
        if route:
            return route.text_colour
        config = self.context.config
        if not self.offline and self.source == 'ais' and config.ais_colour:
            return helpers.generate_text_colour(config.ais_colour)
        return helpers.generate_text_colour('989898')
    
    @property
    def departure(self):
        '''Returns the departure associated with this position'''
        return repositories.departure.find(self.context, self.trip_id, self.sequence)
    
    def __eq__(self, other):
        return self.vehicle == other.vehicle
    
    def __lt__(self, other):
        return self.vehicle < other.vehicle
    
    def get_json(self):
        '''Returns a representation of this position in JSON-compatible format'''
        data = {
            'vehicle_id': self.vehicle.id,
            'vehicle_name': str(self.vehicle).replace("'", '&apos;'),
            'vehicle_url_id': str(self.vehicle.url_id),
            'system_id': self.system.id,
            'system': str(self.system),
            'agency_id': self.context.agency_id,
            'lon': self.lon,
            'lat': self.lat,
            'colour': self.colour,
            'text_colour': self.text_colour,
            'offline': self.offline,
            'source': self.source,
            'enable_stacked_headsigns': self.context.config.enable_stacked_headsigns,
            'show_occupancy': self.context.config.show_occupancy,
            'vehicle_icon': self.vehicle.icon,
        }
        year_model = self.vehicle.year_model
        if year_model:
            data['vehicle_year_model'] = year_model.replace("'", '&apos;')
        else:
            data['vehicle_year_model'] = 'Unknown Year/Model'
        decoration = self.vehicle.find_decoration()
        if decoration and decoration.enabled:
            data['decoration'] = str(decoration)
        if self.vehicle.livery:
            data['livery'] = self.vehicle.livery
        trip = self.trip
        if trip:
            departure = self.departure
            if departure and departure.headsign:
                data['headsign'] = str(departure).replace("'", '&apos;')
            else:
                data['headsign'] = str(trip).replace("'", '&apos;')
            data['route_number'] = trip.route.number
            data['system_id'] = trip.context.system_id
            data['shape_id'] = trip.shape_id
        else:
            data['headsign'] = 'Not In Service'
            data['route_number'] = 'NIS'
        stop = self.stop
        if stop:
            data['stop_name'] = str(stop).replace("'", '&apos;')
        occupancy = self.occupancy
        if occupancy:
            data['occupancy_name'] = occupancy.value,
            data['occupancy_status_class'] = occupancy.status_class,
            data['occupancy_icon'] = occupancy.icon,
        bearing = self.bearing
        if bearing is not None:
            data['bearing'] = bearing
        speed = self.speed
        if speed is not None:
            data['speed'] = speed
        adherence = self.adherence
        if adherence:
            data['adherence'] = adherence.get_json()
        timestamp = self.timestamp
        if timestamp:
            data['timestamp'] = timestamp.value
        return data
