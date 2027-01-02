
from bottle import Bottle, HTTPError, static_file, template, request, response, debug, redirect
from datetime import timedelta
from glob import glob
from random import Random
from time import time, sleep
import cherrypy as cp

from database import Database

from models.adherence import Adherence
from models.context import Context
from models.date import Date
from models.download import DownloadTrigger
from models.event import Event
from models.favourite import Favourite, FavouriteSet
from models.log import LogLevel
from models.province import Province
from models.route import RouteType
from models.stop import StopType

import constants
import repositories
import services
import settings

# Increase the version to force CSS reload
VERSION = 79

random = Random()

class Server(Bottle):
    
    __slots__ = (
        'database',
        'running'
    )
    
    def __init__(self, database: Database):
        super().__init__()
        self.running = False
        
        self.database = database
        
        # Static files
        self.add('/style/<name:path>', self.style, add_context=False, validate=False)
        self.add('/img/<name:path>', self.img, add_context=False, validate=False)
        self.add('/js/<name:path>', self.js, add_context=False, validate=False)
        self.add('/robots.txt', self.robots_text, add_context=False, validate=False)
        
        # Pages
        self.add('/', self.home, validate=False)
        self.add('/news', self.news)
        self.add('/map', self.map)
        self.add('/realtime', self.realtime_all)
        self.add('/realtime/routes', self.realtime_routes)
        self.add('/realtime/models', self.realtime_models)
        self.add('/realtime/speed', self.realtime_speed)
        self.add('/fleet', self.fleet)
        self.add('/fleet/<vehicle_id>', self.fleet_overview)
        self.add('/fleet/<vehicle_id>/map', self.fleet_map)
        self.add('/fleet/<vehicle_id>/history', self.fleet_history)
        self.add('/history', self.history_last_seen)
        self.add('/history/first-seen', self.history_first_seen)
        self.add('/history/transfers', self.history_transfers)
        self.add('/routes', self.routes_list)
        self.add('/routes/map', self.routes_map)
        self.add('/routes/<route_number>', self.route_overview)
        self.add('/routes/<route_number>/map', self.route_map)
        self.add('/routes/<route_number>/schedule', self.route_schedule)
        self.add('/routes/<route_number>/schedule/<date_string:re:\\d{4}-\\d{2}-\\d{2}>', self.route_schedule_date)
        self.add('/blocks', self.blocks_overview)
        self.add('/blocks/schedule', self.blocks_schedule)
        self.add('/blocks/schedule/<date_string:re:\\d{4}-\\d{2}-\\d{2}>', self.blocks_schedule_date)
        self.add('/blocks/<block_id>', self.block_overview)
        self.add('/blocks/<block_id>/map', self.block_map)
        self.add('/blocks/<block_id>/history', self.block_history)
        self.add('/trips/<trip_id>', self.trip_overview)
        self.add('/trips/<trip_id>/map', self.trip_map)
        self.add('/trips/<trip_id>/history', self.trip_history)
        self.add('/stops', self.stops)
        self.add('/stops/stations', self.stations)
        self.add('/stops/<stop_number>', self.stop_overview)
        self.add('/stops/<stop_number>/map', self.stop_map)
        self.add('/stops/<stop_number>/schedule', self.stop_schedule)
        self.add('/stops/<stop_number>/schedule/<date_string:re:\\d{4}-\\d{2}-\\d{2}>', self.stop_schedule_date)
        self.add('/about', self.about)
        self.add('/nearby', self.nearby)
        self.add('/health', self.health)
        self.add('/personalize', self.personalize)
        self.add('/favourites', self.favourites)
        self.add('/systems', self.systems)
        self.add('/random', self.random)
        self.add('/admin', self.admin, require_admin=True)
        self.add('/admin/logs', self.admin_logs, require_admin=True)
        
        # API endpoints
        self.add('/api/health-check', self.api_health_check, add_context=False, validate=False)
        self.add('/api/positions', self.api_positions, validate=False)
        self.add('/api/shape/<shape_id>', self.api_shape, validate=False)
        self.add('/api/stops', self.api_stops, validate=False)
        self.add('/api/route-indicators', self.api_route_indicators, validate=False)
        self.add('/api/search', self.api_search, method='POST', validate=False)
        self.add('/api/admin/reload-orders', self.api_admin_reload_orders, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/reload-systems', self.api_admin_reload_systems, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/reload-themes', self.api_admin_reload_themes, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/restart-cron', self.api_admin_restart_cron, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/backup-database', self.api_admin_backup_database, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/reset-cache/<reset_system_id>', self.api_admin_reset_cache, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/reload-gtfs/<reload_system_id>', self.api_admin_reload_gtfs, method='POST', add_context=False, require_admin=True, validate=False)
        self.add('/api/admin/reload-realtime/<reload_system_id>', self.api_admin_reload_realtime, method='POST', add_context=False, require_admin=True, validate=False)
        
        # Deprecated
        self.add('/bus/<vehicle_id>', self.bus_overview)
        self.add('/bus/<vehicle_id>/map', self.bus_map)
        self.add('/bus/<vehicle_id>/history', self.bus_history)
        self.add('/bus/<agency_id>/<vehicle_id>', self.agency_bus_overview)
        self.add('/bus/<agency_id>/<vehicle_id>/map', self.agency_bus_map)
        self.add('/bus/<agency_id>/<vehicle_id>/history', self.agency_bus_history)
        self.add('/themes', self.themes)
        
        # Errors
        self.error(403)(self.error_403)
        self.error(404)(self.error_404)
        self.error(500)(self.error_500)
    
    def start(self, args):
        '''Loads all required data and launches the server'''
        self.running = True
        
        services.log.info('Server started')
        
        cp.config.update('server.conf')
        
        self.database.connect()
        
        if args.debug:
            services.log.debug('Starting bottle in DEBUG mode')
            debug(True)
        if args.reload:
            services.log.debug('Forcing GTFS redownload')
        if args.updatedb:
            services.log.debug('Forcing database refresh')
        
        repositories.order.load()
        repositories.system.load()
        repositories.theme.load()
        
        repositories.position.delete_all()
        
        cp.tree.graft(services.log.get_access_logger(self), '/')
        cp.server.start()
        
        for system in repositories.system.find_all():
            context = system.context
            if self.running:
                try:
                    services.gtfs.load(context, DownloadTrigger.LAUNCH_FLAG, args.reload, args.updatedb)
                    if not services.gtfs.validate(context):
                        services.gtfs.load(context, DownloadTrigger.NEAR_END_DATE, context.config.enable_force_gtfs)
                    services.realtime.update(context, force=True)
                except Exception as e:
                    services.log.error(f'Error loading data for {context}: {e}')
                if not system.gtfs_downloaded or not services.realtime.validate(context):
                    system.reload_backoff.increase_value()
        if self.running:
            try:
                services.realtime.update_records()
            except Exception as e:
                services.log.error(f'Error updating records: {e}')
            services.cron.start()
    
    def stop(self):
        '''Terminates the server'''
        services.log.info('Server shut down')
        self.running = False
        services.cron.stop()
        self.database.disconnect()
        if cp.server.running:
            cp.server.stop()
    
    def validate_admin(self):
        '''Checks if the admin key in the query/cookie matches the expected admin key'''
        return not settings.current.admin_key or self.query_cookie('admin_key', max_age_days=1) == settings.current.admin_key
    
    def page(self, context: Context, file, title, path=None, path_args=None, enable_refresh=True, include_maps=False, full_map=False, **kwargs):
        '''Returns an HTML page with the given file name and details'''
        is_admin = self.validate_admin()
        
        province = settings.current.province
        
        if context.agency_id == 'bc-transit' or context.agency_id == 'calgary-transit' or (context.agency is None and province == Province.BC):
            all_positions = repositories.position.find_all(context.without_system())
            show_error_banner = len(all_positions) == 0
        else:
            show_error_banner = False
        
        time_format = self.query_cookie('time_format')
        vehicle_marker_style = self.query_cookie('vehicle_marker_style')
        hide_systems = self.query_cookie('hide_systems') != 'no'
        favourite_systems = self.query_cookie('favourite_systems')
        if favourite_systems:
            favourite_system_ids = set(favourite_systems.split(','))
        else:
            favourite_system_ids = set()
        if context.system:
            last_updated = context.system.last_updated
        else:
            last_updated = services.realtime.get_last_updated()
        today = context.today
        now = context.now
        timestamp = context.timestamp
        theme_id = self.query_cookie('theme')
        theme = repositories.theme.find(theme_id)
        if not theme:
            if today.month == 10 and today.day == 31:
                theme = repositories.theme.find('halloween')
            elif today.month == 12 and today.day == 25:
                theme = repositories.theme.find('christmas')
            else:
                theme = repositories.theme.find(province.default_theme_id)
        theme_variant = self.query_cookie('theme_variant')
        high_contrast = self.query_cookie('high_contrast') == 'enabled'
        show_help_text = self.query_cookie('show_help_text', 'yes') == 'yes'
        return template(f'pages/{file}',
            settings=settings.current,
            province=province,
            version=VERSION,
            title=title,
            path=path or [],
            path_args=path_args or {},
            context=context,
            config=context.config,
            enable_refresh=enable_refresh,
            include_maps=include_maps or full_map,
            full_map=full_map,
            regions=repositories.region.find_all(),
            systems=repositories.system.find_all(),
            agencies=repositories.agency.find_all(),
            is_admin=is_admin,
            last_updated=last_updated,
            theme=theme,
            theme_variant=theme_variant,
            high_contrast=high_contrast,
            show_help_text=show_help_text,
            time_format=time_format,
            vehicle_marker_style=vehicle_marker_style,
            hide_systems=hide_systems,
            favourite_system_ids=favourite_system_ids,
            show_speed=request.get_cookie('speed') == '1994',
            show_random=request.get_cookie('random') == 'kumquat',
            today=today,
            now=now,
            timestamp=timestamp,
            svg_cache={},
            show_error_banner=show_error_banner,
            **kwargs
        )
    
    def set_cookie(self, key, value, max_age_days=3650):
        '''Creates a cookie using the given key and value'''
        max_age = 60 * 60 * 24 * max_age_days
        if settings.current.cookie_domain:
            response.set_cookie(key, value, max_age=max_age, domain=settings.current.cookie_domain, path='/')
        else:
            response.set_cookie(key, value, max_age=max_age, path='/')
    
    def query_cookie(self, key, default_value=None, max_age_days=3650):
        '''Creates a cookie if a query value exists, otherwise uses the existing cookie value'''
        value = request.query.get(key)
        if value is not None:
            self.set_cookie(key, value, max_age_days)
            return value
        return request.get_cookie(key, default_value)
    
    def query_context(self, validate=True) -> Context:
        try:
            system_id = request.query['system']
            system = repositories.system.find(system_id)
            if validate and not system:
                raise HTTPError(404)
        except KeyError:
            system = None
        if system:
            agency = system.agency
        else:
            try:
                agency_id = request.query['agency']
                agency = repositories.agency.find(agency_id)
                if validate and not agency:
                    raise HTTPError(404)
            except KeyError:
                agency = None
        return Context(agency, system)
    
    def query_options(self, key, options):
        '''
        Returns the value of the given key from the query and validates that it's in the given options.
        If no value exists or it isn't in the options list, the first option is returned.
        '''
        value = request.query.get(key)
        if value and value in options:
            return value
        return options[0]
    
    def get_favourites(self):
        '''Returns the current set of favourites stored in the cookie'''
        favourites_string = request.get_cookie('favourites', '')
        return FavouriteSet.parse(favourites_string)
    
    def add(self, path, callback, method='GET', add_context=True, require_admin=False, validate=True):
        '''Adds an endpoint to the server'''
        def endpoint(*args, **kwargs):
            if require_admin and not self.validate_admin():
                raise HTTPError(403)
            if settings.current.enable_validation and validate:
                value = request.get_cookie('hvakamsyanab', '')
                if value not in {'v1', 'v2'}:
                    response.status = 404
                    return template('pages/validate', cookie_domain=settings.current.cookie_domain)
            if settings.current.await_realtime:
                while services.cron.updating_realtime:
                    sleep(1)
            if add_context:
                kwargs['context'] = self.query_context()
            start_time = time()
            services.cron.server_loading = True
            try:
                result = callback(*args, **kwargs)
            finally:
                services.cron.server_loading = False
            end_time = time()
            duration = end_time - start_time
            if duration >= 10:
                services.log.warning(f'Slow response to {request.path} ({round(duration, 2)}s)')
            return result
        paths = [path]
        if path != '/':
            paths.append(path + '/')
        self.route(paths, method, callback=endpoint)
    
    # =============================================================
    # Static Files
    # =============================================================
    
    def style(self, name: str):
        return static_file(name, root='./style')
    
    def img(self, name: str):
        return static_file(name, root='./img')
    
    def js(self, name: str):
        return static_file(name, root='./js')
    
    def robots_text(self):
        return static_file('robots.txt', root='.')
    
    # =============================================================
    # Pages
    # =============================================================
    
    def home(self, context: Context):
        province = settings.current.province
        news_views = glob(f'./views/news/{province.path_id}/*.tpl')
        news_views.sort(reverse=True)
        return self.page(
            context=context,
            file='home',
            title='Home',
            enable_refresh=False,
            recent_news_views=news_views[:constants.RECENT_NEWS_POSTS],
            show_more_news=len(news_views) > constants.RECENT_NEWS_POSTS
        )
    
    def news(self, context: Context):
        province = settings.current.province
        news_views = glob(f'./views/news/{province.path_id}/*.tpl')
        news_views.sort(reverse=True)
        if len(news_views) > constants.RECENT_NEWS_POSTS:
            news_views = news_views[constants.RECENT_NEWS_POSTS:]
        return self.page(
            context=context,
            file='news',
            title='News Archive',
            path=['news'],
            enable_refresh=False,
            news_views=news_views
        )
    
    def map(self, context: Context):
        positions = repositories.position.find_all(context, has_location=True)
        auto_refresh = self.query_cookie('auto_refresh', 'false') != 'false'
        show_route_lines = self.query_cookie('show_route_lines', 'false') != 'false'
        show_stops = self.query_cookie('show_stops', 'true') != 'false'
        show_nis = self.query_cookie('show_nis', 'true') != 'false'
        stop_area = repositories.stop.find_area(context)
        return self.page(
            context=context,
            file='map',
            title='Map',
            path=['map'],
            full_map=True,
            positions=sorted(positions, key=lambda p: p.lat),
            auto_refresh=auto_refresh,
            show_route_lines=show_route_lines,
            show_stops=show_stops,
            show_nis=show_nis,
            stop_area=stop_area
        )
    
    def realtime_all(self, context: Context):
        positions = repositories.position.find_all(context)
        show_nis = self.query_cookie('show_nis', 'true') != 'false'
        if not show_nis:
            positions = [p for p in positions if p.trip or p.source == 'ais']
        order_ids = {p.vehicle.order_id for p in positions if p.vehicle.order_id}
        orders = sorted([o for o in repositories.order.find_all(context) if o.id in order_ids])
        return self.page(
            context=context,
            file='realtime/all',
            title='Realtime',
            path=['realtime'],
            positions=positions,
            show_nis=show_nis,
            orders=orders
        )
    
    def realtime_routes(self, context: Context):
        positions = repositories.position.find_all(context)
        show_nis = self.query_cookie('show_nis', 'true') != 'false'
        if not show_nis:
            positions = [p for p in positions if p.trip or p.source == 'ais']
        return self.page(
            context=context,
            file='realtime/routes',
            title='Realtime',
            path=['realtime', 'routes'],
            positions=positions,
            show_nis=show_nis
        )
    
    def realtime_models(self, context: Context):
        positions = repositories.position.find_all(context)
        show_nis = self.query_cookie('show_nis', 'true') != 'false'
        if not show_nis:
            positions = [p for p in positions if p.trip or p.source == 'ais']
        orders = repositories.order.find_all(context)
        return self.page(
            context=context,
            file='realtime/models',
            title='Realtime',
            path=['realtime', 'models'],
            positions=positions,
            show_nis=show_nis,
            orders = orders
        )
    
    def realtime_speed(self, context: Context):
        self.set_cookie('speed', '1994')
        positions = repositories.position.find_all(context)
        show_nis = self.query_cookie('show_nis', 'true') != 'false'
        if not show_nis:
            positions = [p for p in positions if p.trip or p.source == 'ais']
        return self.page(
            context=context,
            file='realtime/speed',
            title='Realtime',
            path=['realtime', 'speed'],
            positions=[p for p in positions if p.speed is not None],
            show_nis=show_nis
        )
    
    def fleet(self, context: Context):
        orders = repositories.order.find_all(context)
        allocations = repositories.allocation.find_all(context.without_system())
        return self.page(
            context=context,
            file='fleet',
            title='Fleet',
            path=['fleet'],
            orders=[o for o in sorted(orders) if o.visible],
            allocations=allocations
        )
    
    def fleet_overview(self, context: Context, vehicle_id: str):
        if not context.agency:
            vehicles = repositories.order.find_vehicles(vehicle_id)
            if vehicles:
                if len(vehicles) == 1:
                    vehicle = vehicles[0]
                    redirect(vehicle.url())
                return self.page(
                    context=context,
                    file='vehicle/choose',
                    title=f'Choose a {context.format_model_category()}',
                    vehicle_id=vehicle_id,
                    vehicles=sorted(vehicles)
                )
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        vehicle = context.find_vehicle(vehicle_id)
        allocation = repositories.allocation.find_active(context.without_system(), vehicle_id)
        if (not vehicle.order_id and not allocation) or not vehicle.visible:
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        order = repositories.order.find_order(context, vehicle.order_id)
        position = repositories.position.find(context.agency_id, vehicle_id)
        if allocation:
            last_position = allocation.last_position
        else:
            last_position = None
        records = repositories.record.find_all(context.without_system(), vehicle_id=vehicle_id, limit=20)
        if vehicle.livery:
            livery = context.agency.get_livery(vehicle.livery)
        else:
            livery = None
        if position and position.trip and position.sequence is not None:
            upcoming_departures = repositories.departure.find_upcoming(position.context, position.trip_id, position.sequence)
        else:
            upcoming_departures = []
        model = vehicle.model
        nearest_stop_position = position or last_position
        if nearest_stop_position and nearest_stop_position.lat is not None and nearest_stop_position.lon is not None and nearest_stop_position.source == 'ais':
            stops = repositories.stop.find_all(nearest_stop_position.context)
            if stops:
                stops = sorted(stops, key=lambda s: s.get_distance(nearest_stop_position.lat, nearest_stop_position.lon))
                nearest_stop = stops[0]
            else:
                nearest_stop = None
        else:
            nearest_stop = None
        if model and model.type.category.prefix_title:
            title = f'{model.type.category} {vehicle}'
        else:
            title = str(vehicle)
        return self.page(
            context=context,
            file='vehicle/overview',
            title=title,
            include_maps=bool(position) or bool(last_position),
            vehicle=vehicle,
            order=order,
            position=position,
            last_position=last_position,
            records=records,
            livery=livery,
            upcoming_departures=upcoming_departures,
            nearest_stop=nearest_stop,
            allocation=allocation,
            favourite=Favourite('vehicle', vehicle),
            favourites=self.get_favourites(),
            show_connections=self.query_cookie('show_connections', 'true') != 'false',
        )
    
    def fleet_map(self, context: Context, vehicle_id: str):
        if not context.agency:
            vehicles = repositories.order.find_vehicles(vehicle_id)
            if vehicles:
                if len(vehicles) == 1:
                    vehicle = vehicles[0]
                    redirect(vehicle.url())
                return self.page(
                    context=context,
                    file='vehicle/choose',
                    title=f'Choose a {context.format_model_category()}',
                    vehicle_id=vehicle_id,
                    vehicles=sorted(vehicles)
                )
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        vehicle = context.find_vehicle(vehicle_id)
        allocation = repositories.allocation.find_active(context.without_system(), vehicle_id)
        if (not vehicle.order_id and not allocation) or not vehicle.visible:
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        position = repositories.position.find(context.agency_id, vehicle_id)
        if allocation:
            last_position = allocation.last_position
        else:
            last_position = None
        model = vehicle.model
        nearest_stop_position = position or last_position
        if nearest_stop_position and nearest_stop_position.lat is not None and nearest_stop_position.lon is not None and nearest_stop_position.source == 'ais':
            stops = repositories.stop.find_all(nearest_stop_position.context)
            if stops:
                stops = sorted(stops, key=lambda s: s.get_distance(nearest_stop_position.lat, nearest_stop_position.lon))
                nearest_stop = stops[0]
            else:
                nearest_stop = None
        else:
            nearest_stop = None
        if model and model.type.category.prefix_title:
            title = f'{model.type.category} {vehicle}'
        else:
            title = str(vehicle)
        return self.page(
            context=context,
            file='vehicle/map',
            title=title,
            full_map=bool(position) or bool(last_position),
            vehicle=vehicle,
            allocation=allocation,
            position=position,
            last_position=last_position,
            nearest_stop=nearest_stop,
            favourite=Favourite('vehicle', vehicle),
            favourites=self.get_favourites()
        )
    
    def fleet_history(self, context: Context, vehicle_id: str):
        if not context.agency:
            vehicles = repositories.order.find_vehicles(vehicle_id)
            if vehicles:
                if len(vehicles) == 1:
                    vehicle = vehicles[0]
                    redirect(vehicle.url())
                return self.page(
                    context=context,
                    file='vehicle/choose',
                    title=f'Choose a {context.format_model_category()}',
                    vehicle_id=vehicle_id,
                    vehicles=sorted(vehicles)
                )
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        vehicle = context.find_vehicle(vehicle_id)
        allocations = repositories.allocation.find_all(context.without_system(), vehicle_id)
        if (not vehicle.order_id and not allocations) or not vehicle.visible:
            return self.page(
                context=context,
                file='vehicle/invalid',
                title=f'Unknown {context.format_model_category()}',
                vehicle_id=vehicle_id
            )
        allocation = next((a for a in allocations if a.active), None)
        try:
            page = int(request.query['page'])
        except (KeyError, ValueError):
            page = 1
        items_per_page = 100
        total_items = repositories.record.count(context.without_system(), vehicle_id=vehicle_id)
        if page < 1:
            records = []
        else:
            records = repositories.record.find_all(context.without_system(), vehicle_id=vehicle_id, limit=items_per_page, page=page)
        transfers = repositories.transfer.find_all_by_vehicle(context, vehicle_id)
        events = []
        first_seen_dates = {a.first_seen for a in allocations}
        if first_seen_dates:
            events.append(Event(min(first_seen_dates), 'First Seen'))
        first_tracked_dates = {a.first_record.date for a in allocations if a.first_record}
        if first_tracked_dates:
            events.append(Event(min(first_tracked_dates), 'First Tracked'))
        last_seen_dates = {a.last_seen for a in allocations}
        if last_seen_dates:
            events.append(Event(max(last_seen_dates), 'Last Seen'))
        last_tracked_dates = {a.last_record.date for a in allocations if a.last_record}
        if last_tracked_dates:
            events.append(Event(max(last_tracked_dates), 'Last Tracked'))
        for transfer in transfers:
            events.append(Event(transfer.date, 'Transferred',  f'{transfer.old_context} to {transfer.new_context}'))
        model = vehicle.model
        if model and model.type.category.prefix_title:
            title = f'{model.type.category} {vehicle}'
        else:
            title = str(vehicle)
        return self.page(
            context=context,
            file='vehicle/history',
            title=title,
            vehicle=vehicle,
            allocation=allocation,
            records=records,
            allocations=sorted(allocations, reverse=True),
            events=events,
            favourite=Favourite('vehicle', vehicle),
            favourites=self.get_favourites(),
            page=page,
            items_per_page=items_per_page,
            total_items=total_items
        )
    
    def history_last_seen(self, context: Context):
        show_transfers = self.query_cookie('show_transfers', 'true') == 'true'
        allocations = [a for a in repositories.allocation.find_all_last_seen(context, None if show_transfers else True) if a.vehicle.visible]
        try:
            days = int(request.query['days'])
        except (KeyError, ValueError):
            days = None
        if days:
            date = context.today - timedelta(days=days)
            allocations = [a for a in allocations if a.last_date > date]
        order_ids = {a.vehicle.order_id for a in allocations if a.vehicle.order_id}
        orders = sorted([o for o in repositories.order.find_all(context) if o.id in order_ids])
        return self.page(
            context=context,
            file='history/last_seen',
            title=f'{context.format_model_category()} History',
            path=['history'],
            path_args={
                'days': days
            },
            allocations=sorted(allocations, key=lambda a: a.vehicle),
            show_transfers=show_transfers,
            orders=orders,
            days=days
        )
    
    def history_first_seen(self, context: Context):
        show_transfers = self.query_cookie('show_transfers', 'true') == 'true'
        allocations = [a for a in repositories.allocation.find_all_first_seen(context, None if show_transfers else True) if a.vehicle.visible]
        return self.page(
            context=context,
            file='history/first_seen',
            title=f'{context.format_model_category()} History',
            path=['history', 'first-seen'],
            allocations=sorted(allocations, key=lambda a: (a.first_date, a.first_time, a.vehicle), reverse=True),
            show_transfers=show_transfers
        )
    
    def history_transfers(self, context: Context):
        try:
            page = int(request.query['page'])
        except (KeyError, ValueError):
            page = 1
        filter = request.query.get('filter')
        if filter == 'from':
            transfers = repositories.transfer.find_all(context, Context())
        elif filter == 'to':
            transfers = repositories.transfer.find_all(Context(), context)
        else:
            transfers = repositories.transfer.find_all(context, context)
        visible_transfers = [t for t in transfers if t.new_vehicle.visible]
        items_per_page = 100
        start_index = (page - 1) * items_per_page
        end_index = page * items_per_page
        if page < 1:
            paged_transfers = []
        else:
            paged_transfers = visible_transfers[start_index:end_index]
        return self.page(
            context=context,
            file='history/transfers',
            title='Transfers',
            path=['history', 'transfers'],
            transfers=visible_transfers,
            paged_transfers=paged_transfers,
            page=page,
            items_per_page=items_per_page,
            total_items=len(visible_transfers),
            filter=filter
        )
    
    def routes_list(self, context: Context):
        if context.system:
            routes = repositories.route.find_all(context)
            context.system.update_route_caches([r.id for r in routes])
        else:
            routes = []
        return self.page(
            context=context,
            file='routes/list',
            title='Routes',
            path=['routes'],
            enable_refresh=False,
            routes=sorted(r for r in routes if r.type != RouteType.UNKNOWN)
        )
    
    def routes_map(self, context: Context):
        routes = repositories.route.find_all(context)
        routes = [r for r in routes if r.type != RouteType.UNKNOWN]
        show_route_numbers = self.query_cookie('show_route_numbers', 'true') != 'false'
        points = repositories.point.find_all(context)
        points_by_shape_id = {}
        for point in points:
            points_by_shape_id.setdefault((point.context, point.shape_id), []).append(point)
        shapes = []
        for route in sorted(routes):
            for shape_id in route.shape_ids:
                shape_points = points_by_shape_id.get((route.context, shape_id))
                if shape_points:
                    shapes.append({
                        'shape_id': shape_id,
                        'points': [p.get_json() for p in shape_points],
                        'colour': route.colour,
                        'text_colour': route.text_colour,
                        'line_width': route.type.line_width,
                    })
        return self.page(
            context=context,
            file='routes/map',
            title='Routes',
            path=['routes', 'map'],
            enable_refresh=False,
            full_map=len(routes) > 0,
            routes=routes,
            shapes=shapes,
            show_route_numbers=show_route_numbers
        )
    
    def route_overview(self, context: Context, route_number: str):
        route_number=route_number.replace('-and-', '/')
        if not context.system:
            routes = repositories.route.find_all(context, route_number=route_number)
            if routes:
                if len(routes) == 1:
                    route = routes[0]
                    redirect(route.url())
                return self.page(
                    context=context,
                    file='routes/choose',
                    title='Choose a Route',
                    route_number=route_number,
                    routes=sorted(routes)
                )
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=[]
            )
        if context.config.prefer_route_id:
            route = context.system.get_route(route_id=route_number)
        else:
            route = context.system.get_route(number=route_number)
        if not route:
            alt_routes = repositories.route.find_all(context.without_system(), route_number=route_number)
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=sorted(alt_routes)
            )
        trips = sorted(route.get_trips(date=context.today))
        assignments = repositories.assignment.find_all(context, route_id=route.id)
        return self.page(
            context=context,
            file='route/overview',
            title=str(route),
            include_maps=len(route.trips) > 0,
            route=route,
            trips=trips,
            recorded_today=repositories.record.find_recorded_today(context, [t.id for t in trips]),
            assignments={a.block_id: a for a in assignments},
            positions=repositories.position.find_all(context, route_id=route.id),
            favourite=Favourite('route', route),
            favourites=self.get_favourites()
        )
    
    def route_map(self, context: Context, route_number: str):
        route_number=route_number.replace('-and-', '/')
        if not context.system:
            routes = repositories.route.find_all(context, route_number=route_number)
            if routes:
                if len(routes) == 1:
                    route = routes[0]
                    redirect(route.url('map'))
                return self.page(
                    context=context,
                    file='routes/choose',
                    title='Choose a Route',
                    route_number=route_number,
                    routes=sorted(routes)
                )
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=[]
            )
        if context.config.prefer_route_id:
            route = context.system.get_route(route_id=route_number)
        else:
            route = context.system.get_route(number=route_number)
        if not route:
            alt_routes = repositories.route.find_all(context.without_system(), route_number=route_number)
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=sorted(alt_routes)
            )
        return self.page(
            context=context,
            file='route/map',
            title=str(route),
            full_map=len(route.trips) > 0,
            route=route,
            departures=repositories.departure.find_all(context, route_id=route.id),
            positions=repositories.position.find_all(context, route_id=route.id),
            favourite=Favourite('route', route),
            favourites=self.get_favourites()
        )
    
    def route_schedule(self, context: Context, route_number: str):
        if not context.config.enable_sheets:
            return self.route_schedule_date(context, route_number, context.today.format_db())
        route_number=route_number.replace('-and-', '/')
        if not context.system:
            routes = repositories.route.find_all(context, route_number=route_number)
            if routes:
                if len(routes) == 1:
                    route = routes[0]
                    redirect(route.url('schedule'))
                return self.page(
                    context=context,
                    file='routes/choose',
                    title='Choose a Route',
                    route_number=route_number,
                    routes=sorted(routes)
                )
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=[]
            )
        if context.config.prefer_route_id:
            route = context.system.get_route(route_id=route_number)
        else:
            route = context.system.get_route(number=route_number)
        if not route:
            alt_routes = repositories.route.find_all(context.without_system(), route_number=route_number)
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=sorted(alt_routes)
            )
        return self.page(
            context=context,
            file='route/schedule',
            title=str(route),
            enable_refresh=False,
            route=route,
            favourite=Favourite('route', route),
            favourites=self.get_favourites()
        )
    
    def route_schedule_date(self, context: Context, route_number: str, date_string: str):
        route_number=route_number.replace('-and-', '/')
        if not context.system:
            routes = repositories.route.find_all(context, route_number=route_number)
            if routes:
                if len(routes) == 1:
                    route = routes[0]
                    redirect(route.url('schedule', date_string))
                return self.page(
                    context=context,
                    file='routes/choose',
                    title='Choose a Route',
                    route_number=route_number,
                    routes=sorted(routes)
                )
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=[]
            )
        if context.config.prefer_route_id:
            route = context.system.get_route(route_id=route_number)
        else:
            route = context.system.get_route(number=route_number)
        if not route:
            alt_routes = repositories.route.find_all(context.without_system(), route_number=route_number)
            return self.page(
                context=context,
                file='route/invalid',
                title='Unknown Route',
                route_number=route_number,
                alt_routes=sorted(alt_routes)
            )
        date = Date.parse(date_string, context.config.timezone)
        return self.page(
            context=context,
            file='route/date',
            title=str(route),
            enable_refresh=False,
            route=route,
            date=date,
            favourite=Favourite('route', route),
            favourites=self.get_favourites()
        )
    
    def blocks_overview(self, context: Context):
        if context.system and context.config.realtime_enabled:
            recorded_vehicles = repositories.record.find_recorded_today_by_block(context)
        else:
            recorded_vehicles = {}
        return self.page(
            context=context,
            file='blocks/overview',
            title='Blocks',
            path=['blocks'],
            recorded_vehicles=recorded_vehicles
        )
    
    def blocks_schedule(self, context: Context):
        return self.page(
            context=context,
            file='blocks/schedule',
            title='Blocks',
            path=['blocks', 'schedule'],
            enable_refresh=False
        )
    
    def blocks_schedule_date(self, context: Context, date_string: str):
        date = Date.parse(date_string, context.config.timezone)
        return self.page(
            context=context,
            file='blocks/date',
            title='Blocks',
            path=[f'blocks', 'schedule', date_string],
            enable_reload=False,
            date=date
        )
    
    def block_overview(self, context: Context, block_id: str):
        if not context.system:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            blocks = [s.get_block(block_id) for s in systems]
            if blocks:
                if len(blocks) == 1:
                    block = blocks[0]
                    redirect(block.url())
                return self.page(
                    context=context,
                    file='blocks/choose',
                    title='Choose a Block',
                    block_id=block_id,
                    blocks=sorted(blocks)
                )
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=[]
            )
        block = context.system.get_block(block_id)
        if not block:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            alt_blocks = [s.get_block(block_id) for s in systems]
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=sorted(alt_blocks)
            )
        return self.page(
            context=context,
            file='block/overview',
            title=f'Block {block.id}',
            include_maps=True,
            block=block,
            positions=repositories.position.find_all(context, block_id=block_id),
            assignment=repositories.assignment.find_by_context(context, block_id)
        )
    
    def block_map(self, context: Context, block_id: str):
        if not context.system:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            blocks = [s.get_block(block_id) for s in systems]
            if blocks:
                if len(blocks) == 1:
                    block = blocks[0]
                    redirect(block.url('map'))
                return self.page(
                    context=context,
                    file='blocks/choose',
                    title='Choose a Block',
                    block_id=block_id,
                    blocks=sorted(blocks)
                )
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=[]
            )
        block = context.system.get_block(block_id)
        if not block:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            alt_blocks = [s.get_block(block_id) for s in systems]
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=sorted(alt_blocks)
            )
        return self.page(
            context=context,
            file='block/map',
            title=f'Block {block.id}',
            full_map=True,
            block=block,
            departures=repositories.departure.find_all(context, block_id=block_id),
            positions=repositories.position.find_all(context, block_id=block_id)
        )
    
    def block_history(self, context: Context, block_id: str):
        if not context.system:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            blocks = [s.get_block(block_id) for s in systems]
            if blocks:
                if len(blocks) == 1:
                    block = blocks[0]
                    redirect(block.url('history'))
                return self.page(
                    context=context,
                    file='blocks/choose',
                    title='Choose a Block',
                    block_id=block_id,
                    blocks=sorted(blocks)
                )
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=[]
            )
        block = context.system.get_block(block_id)
        if not block:
            systems = [s for s in repositories.system.find_all() if block_id in s.blocks]
            alt_blocks = [s.get_block(block_id) for s in systems]
            return self.page(
                context=context,
                file='block/invalid',
                title='Unknown Block',
                block_id=block_id,
                alt_blocks=sorted(alt_blocks)
            )
        records = repositories.record.find_all(context, block_id=block_id)
        order_ids = {r.vehicle.order_id for r in records if r.vehicle.order_id}
        orders = sorted([o for o in repositories.order.find_all(context) if o.id in order_ids])
        events = []
        if records:
            events.append(Event(records[0].date, 'Last Tracked'))
            events.append(Event(records[-1].date, 'First Tracked'))
        return self.page(
            context=context,
            file='block/history',
            title=f'Block {block.id}',
            block=block,
            orders=orders,
            records=records,
            events=events
        )
    
    def trip_overview(self, context: Context, trip_id: str):
        if not context.system:
            trips = repositories.trip.find_all(context, trip_id=trip_id)
            if trips:
                if len(trips) == 1:
                    trip = trips[0]
                    redirect(trip.url())
                return self.page(
                    context=context,
                    file='trips/choose',
                    title='Choose a Trip',
                    trip_id=trip_id,
                    trips=sorted(trips)
                )
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=[]
            )
        trip = context.system.get_trip(trip_id)
        if not trip:
            alt_trips = repositories.trip.find_all(context.without_system(), trip_id=trip_id)
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=sorted(alt_trips)
            )
        return self.page(
            context=context,
            file='trip/overview',
            title=f'Trip {trip.id}',
            include_maps=True,
            trip=trip,
            positions=repositories.position.find_all(context, trip_id=trip_id),
            assignment=repositories.assignment.find_by_context(context, trip.block_id),
            show_connections=self.query_cookie('show_connections', 'true') != 'false',
        )
    
    def trip_map(self, context: Context, trip_id: str):
        if not context.system:
            trips = repositories.trip.find_all(context, trip_id=trip_id)
            if trips:
                if len(trips) == 1:
                    trip = trips[0]
                    redirect(trip.url('map'))
                return self.page(
                    context=context,
                    file='trips/choose',
                    title='Choose a Trip',
                    trip_id=trip_id,
                    trips=sorted(trips)
                )
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=[]
            )
        trip = context.system.get_trip(trip_id)
        if not trip:
            alt_trips = repositories.trip.find_all(context.without_system(), trip_id=trip_id)
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=sorted(alt_trips)
            )
        return self.page(
            context=context,
            file='trip/map',
            title=f'Trip {trip.id}',
            full_map=True,
            trip=trip,
            positions=repositories.position.find_all(context, trip_id=trip_id)
        )
    
    def trip_history(self, context: Context, trip_id: str):
        if not context.system:
            trips = repositories.trip.find_all(context, trip_id=trip_id)
            if trips:
                if len(trips) == 1:
                    trip = trips[0]
                    redirect(trip.url('history'))
                return self.page(
                    context=context,
                    file='trips/choose',
                    title='Choose a Trip',
                    trip_id=trip_id,
                    trips=sorted(trips)
                )
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=[]
            )
        trip = context.system.get_trip(trip_id)
        if not trip:
            alt_trips = repositories.trip.find_all(context.without_system(), trip_id=trip_id)
            return self.page(
                context=context,
                file='trip/invalid',
                title='Unknown Trip',
                trip_id=trip_id,
                alt_trips=sorted(alt_trips)
            )
        records = repositories.record.find_all(context, trip_id=trip_id)
        order_ids = {r.vehicle.order_id for r in records if r.vehicle.order_id}
        orders = sorted([o for o in repositories.order.find_all(context) if o.id in order_ids])
        events = []
        if records:
            events.append(Event(records[0].date, 'Last Tracked'))
            events.append(Event(records[-1].date, 'First Tracked'))
        return self.page(
            context=context,
            file='trip/history',
            title=f'Trip {trip.id}',
            trip=trip,
            records=records,
            orders=orders,
            events=events
        )
    
    def stops(self, context: Context):
        path_args = {}
        search = request.query.get('search')
        if search:
            path_args['search'] = search
        routes_query = request.query.get('routes')
        if routes_query:
            routes_filter = [r for r in routes_query.split(',') if r]
        else:
            routes_filter = []
        sort = self.query_options('sort', ['name', 'number'])
        if sort == 'number' and not context.config.show_stop_number:
            sort = 'name'
        if sort != 'name':
            path_args['sort'] = sort
        sort_order = self.query_options('sort_order', ['asc', 'desc'])
        if sort_order != 'asc':
            path_args['sort_order'] = sort_order
        try:
            page = int(request.query['page'])
        except (KeyError, ValueError):
            page = 1
        items_per_page = 100
        if context.system:
            stops = context.system.get_stops()
            show_stations_tab = any(s.type == StopType.STATION for s in stops)
            stops = [s for s in stops if s.type != StopType.STATION]
            if search:
                stops = [s for s in stops if search.lower() in s.name.lower()]
            for route_url_id in routes_filter:
                stops = [s for s in stops if route_url_id in {r.url_id for r in s.routes}]
            if sort == 'number':
                stops.sort(key=lambda s: s.key, reverse=sort_order == 'desc')
            elif sort == 'name':
                stops.sort(key=lambda s: s.name, reverse=sort_order == 'desc')
            total_items = len(stops)
            start_index = (page - 1) * items_per_page
            end_index = page * items_per_page
            if page < 1:
                stops = []
            else:
                stops = stops[start_index:end_index]
            context.system.update_stop_caches([s.id for s in stops])
        else:
            stops = []
            show_stations_tab = False
            total_items = 0
        return self.page(
            context=context,
            file='stops/stops',
            title='Stops',
            path=['stops'],
            path_args=path_args,
            enable_refresh=False,
            stops=stops,
            show_stations_tab=show_stations_tab,
            search=search,
            routes_filter=routes_filter,
            sort=sort,
            sort_order=sort_order,
            page=page,
            items_per_page=items_per_page,
            total_items=total_items
        )
    
    def stations(self, context: Context):
        if context.system:
            stops = [s for s in context.system.get_stops() if s.type == StopType.STATION]
            context.system.update_stop_caches([s.id for s in stops])
        else:
            stops = []
        return self.page(
            context=context,
            file='stops/stations',
            title='Stations',
            path=['stops', 'stations'],
            stops=stops
        )
    
    def stop_overview(self, context: Context, stop_number: str):
        if not context.system:
            stops = repositories.stop.find_all(context, stop_number=stop_number)
            if stops:
                if len(stops) == 1:
                    stop = stops[0]
                    redirect(stop.url())
                return self.page(
                    context=context,
                    file='stops/choose',
                    title='Choose a Stop',
                    stop_number=stop_number,
                    stops=sorted(stops)
                )
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=[]
            )
        if context.config.prefer_stop_id:
            stop = context.system.get_stop(stop_id=stop_number)
        else:
            stop = context.system.get_stop(number=stop_number)
        if not stop:
            alt_stops = repositories.stop.find_all(context.without_system(), stop_number=stop_number)
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=sorted(alt_stops)
            )
        if stop.type == StopType.STATION:
            nearby_stops = []
        else:
            all_stops = context.system.get_stops()
            nearby_stops = sorted({s for s in all_stops if s.is_near(stop.lat, stop.lon) and s != stop and s.type != StopType.STATION})
        child_stops = repositories.stop.find_all(context, parent_id=stop.id)
        if stop.parent_id:
            parent_stop = repositories.stop.find(context, stop_id=stop.parent_id)
        else:
            parent_stop = None
        routes_query = request.query.get('routes')
        if routes_query:
            routes_filter = {r for r in routes_query.split(',') if r}
        else:
            routes_filter = set()
        departures = stop.find_departures(date=context.today)
        trip_ids = [d.trip_id for d in departures]
        positions = repositories.position.find_all(context, trip_id=trip_ids)
        assignments = repositories.assignment.find_all(context, stop_id=stop.id)
        return self.page(
            context=context,
            file='stop/overview',
            title=str(stop),
            include_maps=True,
            stop=stop,
            nearby_stops=nearby_stops,
            child_stops=child_stops,
            parent_stop=parent_stop,
            routes_query=routes_query,
            routes_filter=routes_filter,
            departures=departures,
            recorded_today=repositories.record.find_recorded_today(context, trip_ids),
            assignments={a.block_id: a for a in assignments},
            positions={p.trip.id: p for p in positions},
            favourite=Favourite('stop', stop),
            favourites=self.get_favourites(),
            compact_schedule=self.query_cookie('compact_schedule', 'false') != 'false'
        )
    
    def stop_map(self, context: Context, stop_number: str):
        if not context.system:
            stops = repositories.stop.find_all(context, stop_number=stop_number)
            if stops:
                if len(stops) == 1:
                    stop = stops[0]
                    redirect(stop.url('map'))
                return self.page(
                    context=context,
                    file='stops/choose',
                    title='Choose a Stop',
                    stop_number=stop_number,
                    stops=sorted(stops)
                )
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=[]
            )
        if context.config.prefer_stop_id:
            stop = context.system.get_stop(stop_id=stop_number)
        else:
            stop = context.system.get_stop(number=stop_number)
        if not stop:
            alt_stops = repositories.stop.find_all(context.without_system(), stop_number=stop_number)
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=sorted(alt_stops)
            )
        routes_query = request.query.get('routes')
        if routes_query:
            routes_filter = {r for r in routes_query.split(',') if r}
        else:
            routes_filter = set()
        return self.page(
            context=context,
            file='stop/map',
            title=str(stop),
            full_map=True,
            stop=stop,
            routes_query=routes_query,
            routes_filter=routes_filter,
            adjacent_departures=repositories.departure.find_adjacent(context, stop.id),
            favourite=Favourite('stop', stop),
            favourites=self.get_favourites()
        )
    
    def stop_schedule(self, context: Context, stop_number: str):
        if not context.config.enable_sheets:
            return self.stop_schedule_date(context, stop_number, context.today.format_db())
        if not context.system:
            stops = repositories.stop.find_all(context, stop_number=stop_number)
            if stops:
                if len(stops) == 1:
                    stop = stops[0]
                    redirect(stop.url('schedule'))
                return self.page(
                    context=context,
                    file='stops/choose',
                    title='Choose a Stop',
                    stop_number=stop_number,
                    stops=sorted(stops)
                )
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=[]
            )
        if context.config.prefer_stop_id:
            stop = context.system.get_stop(stop_id=stop_number)
        else:
            stop = context.system.get_stop(number=stop_number)
        if not stop:
            alt_stops = repositories.stop.find_all(context.without_system(), stop_number=stop_number)
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=sorted(alt_stops)
            )
        routes_query = request.query.get('routes')
        if routes_query:
            routes_filter = {r for r in routes_query.split(',') if r}
        else:
            routes_filter = set()
        return self.page(
            context=context,
            file='stop/schedule',
            title=str(stop),
            enable_refresh=False,
            stop=stop,
            routes_query=routes_query,
            routes_filter=routes_filter,
            favourite=Favourite('stop', stop),
            favourites=self.get_favourites(),
            compact_schedule=self.query_cookie('compact_schedule', 'false') != 'false'
        )
    
    def stop_schedule_date(self, context: Context, stop_number: str, date_string: str):
        if not context.system:
            stops = repositories.stop.find_all(context, stop_number=stop_number)
            if stops:
                if len(stops) == 1:
                    stop = stops[0]
                    redirect(stop.url('schedule', date_string))
                return self.page(
                    context=context,
                    file='stops/choose',
                    title='Choose a Stop',
                    stop_number=stop_number,
                    stops=sorted(stops)
                )
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=[]
            )
        if context.config.prefer_stop_id:
            stop = context.system.get_stop(stop_id=stop_number)
        else:
            stop = context.system.get_stop(number=stop_number)
        if not stop:
            alt_stops = repositories.stop.find_all(context.without_system(), stop_number=stop_number)
            return self.page(
                context=context,
                file='stop/invalid',
                title='Unknown Stop',
                stop_number=stop_number,
                alt_stops=sorted(alt_stops)
            )
        date = Date.parse(date_string, context.config.timezone)
        routes_query = request.query.get('routes')
        if routes_query:
            routes_filter = {r for r in routes_query.split(',') if r}
        else:
            routes_filter = set()
        return self.page(
            context=context,
            file='stop/date',
            title=str(stop),
            enable_refresh=False,
            stop=stop,
            date=date,
            routes_query=routes_query,
            routes_filter=routes_filter,
            favourite=Favourite('stop', stop),
            favourites=self.get_favourites(),
            compact_schedule=self.query_cookie('compact_schedule', 'false') != 'false'
        )
    
    def about(self, context: Context):
        return self.page(
            context=context,
            file='about',
            title='About',
            path=['about'],
            enable_refresh=False
        )
    
    def nearby(self, context: Context):
        lat = request.query.get('lat')
        lon = request.query.get('lon')
        if lat is not None and lon is not None:
            lat = float(lat)
            lon = float(lon)
            size = 0.0015
            stops = repositories.stop.find_all(context, lat=lat - (size / 2), lon=lon - (size / 2), size=size)
        else:
            stops = []
        return self.page(
            context=context,
            file='nearby',
            title='Nearby Stops',
            path=['nearby'],
            path_args={
                'lat': lat,
                'lon': lon
            },
            include_maps=lat and lon,
            lat=lat,
            lon=lon,
            stops=stops
        )
    
    def health(self, context: Context):
        positions = repositories.position.find_all(context)
        allocations = [a for a in repositories.allocation.find_all_last_seen(context, None) if a.vehicle.visible]
        average_adherence = Adherence.average([p.adherence for p in positions if p.adherence])

        data_by_system = {}
        if context.system:
            records = repositories.record.find_since(context, context.today - timedelta(days=30))
            records_by_date = {}
            for record in records:
                records_by_date.setdefault(record.date, []).append(record)
            blocks = context.system.get_blocks()
            routes = repositories.route.find_all(context)
            non_trackable_routes = {r for r in routes if r.type != RouteType.BUS}
            if non_trackable_routes:
                blocks = [b for b in blocks if set(b.get_routes()).isdisjoint(non_trackable_routes)]
            data_by_system[context.system] = {
                'records': records_by_date,
                'blocks': blocks,
            }
            history_systems = [context.system]
        else:
            history_systems = [s for s in repositories.system.find_all() if s.config.realtime_enabled and s.config.enable_realtime_trips]
            if context.agency:
                history_systems = [s for s in history_systems if s.agency == context.agency]
            for system in history_systems:
                records = repositories.record.find_since(system.context, system.context.today - timedelta(days=7))
                records_by_date = {}
                for record in records:
                    records_by_date.setdefault(record.date, []).append(record)
                blocks = system.get_blocks()
                routes = repositories.route.find_all(system.context)
                non_trackable_routes = [r for r in routes if r.type != RouteType.BUS]
                if non_trackable_routes:
                    blocks = [b for b in blocks if set(b.get_routes()).isdisjoint(non_trackable_routes)]
                data_by_system[system] = {
                    'records': records_by_date,
                    'blocks': blocks,
                }
        return self.page(
            context=context,
            file='health',
            title='System Health',
            path=['health'],
            positions=positions,
            allocations=allocations,
            average_adherence=average_adherence,
            history_systems=history_systems,
            data_by_system=data_by_system,
        )
    
    def personalize(self, context: Context):
        themes = repositories.theme.find_all()
        return self.page(
            context=context,
            file='personalize',
            title='Personalize',
            path=['personalize'],
            enable_refresh=False,
            themes=themes
        )
    
    def favourites(self, context: Context):
        favourites = self.get_favourites()
        route_positions = {}
        stop_departures = {}
        stop_positions = {}
        stop_assignments = {}
        vehicle_positions = {}
        vehicle_allocations = {}
        vehicle_records = {}
        for favourite in favourites:
            if favourite.type == 'route':
                route_positions[favourite] = repositories.position.find_all(favourite.value.context, route_id=favourite.value.id)
            elif favourite.type == 'stop':
                departures = favourite.value.find_departures(date=context.today)
                stop_departures[favourite] = departures
                trip_ids = [d.trip_id for d in departures]
                positions = repositories.position.find_all(favourite.value.context, trip_id=trip_ids)
                assignments = repositories.assignment.find_all(favourite.value.context, stop_id=favourite.value.id)
                stop_positions[favourite] = {p.trip.id: p for p in positions}
                stop_assignments[favourite] = {a.block_id: a for a in assignments}
            elif favourite.type == 'vehicle':
                vehicle_positions[favourite] = repositories.position.find(favourite.value.agency.id, favourite.value.id)
                vehicle_allocations[favourite] = repositories.allocation.find_active(favourite.value.context.without_system(), favourite.value.id)
                vehicle_records[favourite] = repositories.record.find_all(favourite.value.context.without_system(), vehicle_id=favourite.value.id, limit=5)
        order_ids = {f.value.order_id for f in favourites if f.type == 'vehicle' and f.value.order_id}
        orders = sorted([o for o in repositories.order.find_all(context) if o.id in order_ids])
        return self.page(
            context=context,
            file='favourites',
            title='Favourites',
            path=['favourites'],
            favourites=favourites,
            orders=orders,
            route_positions=route_positions,
            stop_departures=stop_departures,
            stop_positions=stop_positions,
            stop_assignments=stop_assignments,
            vehicle_positions=vehicle_positions,
            vehicle_allocations=vehicle_allocations,
            vehicle_records=vehicle_records
        )
    
    def systems(self, context: Context):
        return self.page(
            context=context,
            file='systems',
            title='Systems',
            path=['systems'],
            enable_refresh=False
        )
    
    def random(self, context: Context):
        self.set_cookie('random', 'kumquat')
        systems = list(repositories.system.find_all())
        system = random.choice(systems)
        context = system.context
        options = ['route', 'stop', 'trip']
        if context.config.enable_blocks:
            options.append('block')
        if context.config.realtime_enabled:
            options.append('vehicle')
        selection = random.choice(options)
        match selection:
            case 'vehicle':
                allocations = system.get_allocations()
                if not allocations:
                    redirect(context.url())
                allocation = random.choice(allocations)
                redirect(context.url('fleet', allocation.vehicle))
            case 'route':
                routes = system.get_routes()
                if not routes:
                    redirect(context.url())
                route = random.choice(routes)
                redirect(context.url('routes', route))
            case 'stop':
                stops = system.get_stops()
                if not stops:
                    redirect(context.url())
                stop = random.choice(stops)
                redirect(context.url('stops', stop))
            case 'block':
                blocks = system.get_blocks()
                if not blocks:
                    redirect(context.url())
                block = random.choice(blocks)
                redirect(context.url('blocks', block))
            case 'trip':
                trips = list(system.get_trips())
                if not trips:
                    redirect(context.url())
                trip = random.choice(trips)
                redirect(context.url('trips', trip))
    
    def admin(self, context: Context):
        return self.page(
            context=context,
            file='admin/management',
            title='Administration',
            path=['admin'],
            enable_refresh=False,
            disable_indexing=True
        )
    
    def admin_logs(self, context: Context):
        logs = services.log.read_logs()
        level = LogLevel.parse(request.query.get('level'))
        total_logs = len(logs)
        if level:
            logs = [l for l in logs if l.level == level]
        return self.page(
            context=context,
            file='admin/logs',
            title='Logs',
            path=['admin', 'logs'],
            enable_refresh=False,
            disable_indexing=True,
            total_logs=total_logs,
            logs=logs[:settings.current.admin_logs_count],
            level=level
        )
    
    # =============================================================
    # API endpoints
    # =============================================================
    
    def api_health_check(self):
        return 'Online'
    
    def api_positions(self, context: Context):
        if context.system:
            last_updated = context.system.last_updated
        else:
            last_updated = services.realtime.get_last_updated()
        if last_updated:
            time_format = request.get_cookie('time_format')
            last_updated_text = last_updated.format_web(time_format)
        else:
            last_updated_text = None
        positions = sorted(repositories.position.find_all(context, has_location=True), key=lambda p: p.lat)
        return {
            'positions': [p.get_json() for p in positions],
            'last_updated': last_updated_text
        }
    
    def api_shape(self, context: Context, shape_id: str):
        route = repositories.route.find_by_shape(context, shape_id)
        points = repositories.point.find_all(context, shape_id)
        return {
            'shape_id': shape_id,
            'points': [p.get_json() for p in points],
            'colour': route.colour,
            'text_colour': route.text_colour,
            'line_width': route.type.line_width,
        }
    
    def api_stops(self, context: Context):
        lat = float(request.query['lat'])
        lon = float(request.query['lon'])
        size = float(request.query.get('size', 0.01))
        stops = repositories.stop.find_all(context, lat=lat, lon=lon, size=size)
        if context.system:
            context.system.update_stop_caches([s.id for s in stops])
        else:
            systems = {s.system for s in stops}
            for system in systems:
                system_stop_ids = [s.id for s in stops if s.system == system]
                system.update_stop_caches(system_stop_ids)
        return {
            'stops': [s.get_json() for s in sorted(stops, key=lambda s: s.lat)]
        }
    
    def api_route_indicators(self, context: Context):
        routes = repositories.route.find_all(context)
        if context.system:
            context.system.update_route_caches([r.id for r in routes])
        else:
            route_ids_by_system = {}
            for route in routes:
                route_ids_by_system.setdefault(route.system, []).append(route.id)
            for (system, system_route_ids) in route_ids_by_system.items():
                system.update_route_caches(system_route_ids)
        indicators = [j for r in routes for j in r.get_indicator_json()]
        return {
            'indicators': sorted(indicators, key=lambda j: j['lat'])
        }
    
    def api_search(self, context: Context):
        query = request.forms.get('query', '')
        page = int(request.forms.get('page', 0))
        count = int(request.forms.get('count', 10))
        include_vehicles = int(request.forms.get('include_vehicles', 1)) == 1
        include_routes = int(request.forms.get('include_routes', 1)) == 1
        include_stops = int(request.forms.get('include_stops', 1)) == 1
        include_blocks = int(request.forms.get('include_blocks', 1)) == 1
        matches = []
        if query != '':
            if context.config.realtime_enabled and include_vehicles:
                vehicle_ids = repositories.allocation.find_vehicle_ids(context)
                matches += repositories.order.find_matches(context, query, vehicle_ids)
            if include_blocks and context.config.enable_blocks and len(query) >= 5:
                matches += repositories.trip.find_block_matches(context, query)
            if include_routes:
                matches += repositories.route.find_matches(context, query)
            if include_stops:
                matches += repositories.stop.find_matches(context, query)
        matches = sorted([m for m in matches if m.value > 0])
        min = page * count
        max = min + count
        return {
            'results': [m.get_json() for m in matches[min:max]],
            'total': len(matches)
        }
    
    def api_admin_reload_orders(self):
        repositories.order.load()
        return 'Success'
    
    def api_admin_reload_systems(self):
        services.cron.stop()
        repositories.position.delete_all()
        repositories.system.load()
        for system in repositories.system.find_all():
            context = system.context
            if self.running:
                try:
                    services.gtfs.load(context, DownloadTrigger.ADMIN)
                    if not services.gtfs.validate(context):
                        services.gtfs.load(context, DownloadTrigger.NEAR_END_DATE, context.config.enable_force_gtfs)
                    services.realtime.update(context)
                except Exception as e:
                    services.log.error(f'Error loading data for {context}: {e}')
                if not system.gtfs_downloaded or not services.realtime.validate(context):
                    system.reload_backoff.increase_value()
        if self.running:
            try:
                services.realtime.update_records()
            except Exception as e:
                services.log.error(f'Error updating records: {e}')
            services.cron.start()
        return 'Success'
    
    def api_admin_reload_themes(self):
        repositories.theme.load()
        return 'Success'
    
    def api_admin_restart_cron(self):
        services.cron.stop()
        services.cron.start()
        return 'Success'
    
    def api_admin_backup_database(self):
        self.database.archive()
        return 'Success'
    
    def api_admin_reset_cache(self, reset_system_id: str):
        system = repositories.system.find(reset_system_id)
        if not system:
            return 'Invalid system'
        system.reset_caches()
        return 'Success'
    
    def api_admin_reload_gtfs(self, reload_system_id: str):
        system = repositories.system.find(reload_system_id)
        if not system:
            return 'Invalid system'
        context = system.context
        try:
            services.gtfs.load(context, DownloadTrigger.ADMIN, True)
            services.realtime.update(context)
            services.realtime.update_records()
            if not system.gtfs_downloaded or not services.realtime.validate(context):
                system.reload_backoff.increase_value()
            return 'Success'
        except Exception as e:
            services.log.error(f'Error loading GTFS data for {context}: {e}')
            return str(e)
    
    def api_admin_reload_realtime(self, reload_system_id: str):
        system = repositories.system.find(reload_system_id)
        if not system:
            return 'Invalid system'
        context = system.context
        try:
            services.realtime.update(context, force=True)
            services.realtime.update_records()
            if not services.realtime.validate(context):
                system.reload_backoff.increase_value()
            return 'Success'
        except Exception as e:
            services.log.error(f'Error loading realtime data for {context}: {e}')
            return str(e)
    
    # =============================================================
    # Deprecated
    # =============================================================
    
    def bus_overview(self, context: Context, vehicle_id: str):
        if not context.agency and settings.current.province == Province.BC:
            context.agency = repositories.agency.find('bc-transit')
        redirect(context.url('fleet', vehicle_id))
    
    def bus_map(self, context: Context, vehicle_id: str):
        if not context.agency and settings.current.province == Province.BC:
            context.agency = repositories.agency.find('bc-transit')
        redirect(context.url('fleet', vehicle_id, 'map'))
    
    def bus_history(self, context: Context, vehicle_id: str):
        if not context.agency and settings.current.province == Province.BC:
            context.agency = repositories.agency.find('bc-transit')
        redirect(context.url('fleet', vehicle_id, 'history'))
    
    def agency_bus_overview(self, context: Context, agency_id: str, vehicle_id: str):
        if not context.agency_id:
            context = Context.find(agency_id=agency_id)
        redirect(context.url('fleet', vehicle_id))
    
    def agency_bus_map(self, context: Context, agency_id: str, vehicle_id: str):
        if not context.agency_id:
            context = Context.find(agency_id=agency_id)
        redirect(context.url('fleet', vehicle_id, 'map'))
    
    def agency_bus_history(self, context: Context, agency_id: str, vehicle_id: str):
        if not context.agency_id:
            context = Context.find(agency_id=agency_id)
        redirect(context.url('fleet', vehicle_id, 'history'))
    
    def themes(self, context: Context):
        redirect(context.url('personalize'))
    
    # =============================================================
    # Errors
    # =============================================================
    
    def error_403(self, error):
        services.log.warning(f'403 response to {request.path}')
        return self.page(
            context=self.query_context(validate=False),
            file='errors/403', 
            title='Forbidden',
            error=error
        )
    
    def error_404(self, error):
        # Not logging due to spam from bots on invalid pages, and browsers attempting to access non-existant icons
        # services.log.warning(f'404 response to {request.path}')
        return self.page(
            context=self.query_context(validate=False),
            file='errors/404',
            title='Not Found',
            error=error
        )
    
    def error_500(self, error):
        services.log.error(f'500 response to {request.path}')
        return self.page(
            context=self.query_context(validate=False),
            file='errors/500',
            title='Internal Error',
            error=error
        )
