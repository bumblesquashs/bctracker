
import os
import signal
from dataclasses import dataclass, field
from crontab import CronTab
from time import sleep

from database import Database

from models.date import Date
from models.download import DownloadTrigger
from models.time import Time
from models.weekday import Weekday

import repositories
import services
import settings

@dataclass(slots=True)
class CronService:
    
    database: Database
    running: bool = field(default=True, init=False)
    updating_realtime: bool = field(default=False, init=False)
    server_loading: bool = field(default=False, init=False)
    
    def __post_init__(self):
        signal.signal(signal.SIGUSR1, lambda sig, frame: self.handle_gtfs())
        signal.signal(signal.SIGUSR2, lambda sig, frame: self.handle_realtime())
    
    def start(self):
        '''Removes any old cron jobs and creates new jobs'''
        self.running = True
        pid = os.getpid()
        with CronTab(user=True) as cron:
            cron.remove_all(comment=settings.current.cron_id)
            
            gtfs_job = cron.new(command=f'kill -s USR1 {pid}', comment=settings.current.cron_id)
            gtfs_job.setall('0 4 * * */1')
            
            realtime_job = cron.new(command=f'kill -s USR2 {pid}', comment=settings.current.cron_id)
            realtime_job.minute.every(1)
    
    def stop(self):
        '''Removes all cron jobs'''
        self.running = False
        with CronTab(user=True) as cron:
            cron.remove_all(comment=settings.current.cron_id)
    
    def handle_gtfs(self):
        '''Reloads GTFS every Monday, or for any system where the current GTFS is no longer valid'''
        date = Date.today(settings.current.province.default_timezone)
        services.log.info(f'Running GTFS cron job for {date}')
        for system in repositories.system.find_all():
            context = system.context
            if self.running:
                try:
                    if context.today.weekday == Weekday.MON or not services.gtfs.validate(context):
                        if context.today.weekday == Weekday.MON:
                            trigger = DownloadTrigger.WEEKLY
                        else:
                            trigger = DownloadTrigger.NEAR_END_DATE
                        services.gtfs.load(context, trigger, context.config.enable_force_gtfs)
                except Exception as e:
                    services.log.error(f'Error loading GTFS data for {context}: {e}')
        if self.running:
            try:
                repositories.record.delete_stale_trip_records()
            except Exception as e:
                services.log.error(f'Error deleting stale trip records: {e}')
            try:
                self.database.archive()
                services.backup.run(date.previous(), include_db=date.weekday == Weekday.MON)
            except Exception as e:
                services.log.error(f'Error running daily backup for {date.previous()}: {e}')
    
    def handle_realtime(self):
        '''Reloads realtime data for every system, and backs up data at midnight'''
        if self.updating_realtime:
            return
        self.updating_realtime = True
        if settings.current.await_realtime:
            while self.server_loading:
                sleep(1)
        timezone = settings.current.province.default_timezone
        date = Date.today(timezone)
        time = Time.now(timezone, accurate_seconds=False)
        services.log.info(f'Running realtime cron job for {date} at {time}')
        for system in repositories.system.find_all():
            context = system.context
            if self.running:
                try:
                    if system.reload_backoff.check():
                        system.reload_backoff.increase_target()
                        services.gtfs.load(context, DownloadTrigger.INVALID_POSITIONS, context.config.enable_force_gtfs)
                    services.realtime.update(context)
                except Exception as e:
                    services.log.error(f'Error loading data for {context}: {e}')
                if system.gtfs_downloaded and services.realtime.validate(context):
                    system.reload_backoff.reset()
                else:
                    system.reload_backoff.increase_value()
        if self.running:
            try:
                services.realtime.update_records()
            except Exception as e:
                services.log.error(f'Error updating records: {e}')
        self.updating_realtime = False
