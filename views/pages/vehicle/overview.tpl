
% from models.model import ModelType

% rebase('base')

% model = vehicle.model

% if position and position.timestamp:
    <script>
        const originalTimestamp = parseFloat("{{ position.timestamp.value }}") * 1000;
    </script>
% end

<div id="page-header">
    <h1 class="row">
        % if model and model.type.category.prefix_title:
            <span>{{ model.type.category }}</span>
        % end
        % include('components/vehicle', enable_link=False)
        % include('components/vehicle_status')
        % include('components/favourite')
    </h1>
    % year_model = vehicle.year_model
    % if year_model:
        <h2>{{! year_model }}</h2>
    % else:
        <h2 class="lighter-text">Unknown Year/Model</h2>
    % end
    <div class="tab-button-bar">
        <span class="tab-button current">Overview</span>
        <a href="{{ context.url('fleet', vehicle, 'map') }}" class="tab-button">Map</a>
        <a href="{{ context.url('fleet', vehicle, 'history') }}" class="tab-button">History</a>
    </div>
</div>

<div class="page-container">
    <div class="sidebar container flex-1">
        <div class="section">
            <div class="header" onclick="toggleSection(this, true)">
                <h2>Realtime Information</h2>
                % include('components/toggle')
            </div>
            <div class="content gap-20">
                % if position:
                    % trip = position.trip
                    % if trip:
                        % include('components/map', map_position=position, map_trip=trip, map_departures=trip.find_departures(), zoom_trips=False, zoom_departures=False)
                    % else:
                        % include('components/map', map_position=position)
                    % end
                % else:
                    % if last_position:
                        <div class="warning-box">
                            % include('components/svg', name='status/warning')
                            <p>Offline — showing last known location</p>
                        </div>
                        % include('components/map', map_position=last_position, offline=True)
                    % elif show_help_text:
                        <div class="warning-box">
                            % include('components/svg', name='status/warning')
                            <p>Offline — last known location not available</p>
                        </div>
                    % end
                    % trip = None
                % end
                
                <div class="info-box">
                    % if position:
                        % if position.source != 'ais':
                            <div class="section">
                                % if trip:
                                    <div class="row space-between">
                                        <h3>
                                            % include('components/headsign', departure=position.departure)
                                        </h3>
                                        % include('components/adherence', adherence=position.adherence, size='large')
                                    </div>
                                % else:
                                    <h3>Not In Service</h3>
                                % end
                            </div>
                        % end
                        
                        % stop = position.stop
                        % if trip:
                            % route = trip.route
                            % block = trip.block
                        % else:
                            % route = None
                            % block = None
                        % end
                        % if route:
                            <div class="section">
                                <div class="row">
                                    % include('components/route')
                                    <a href="{{ route.url() }}">{{! route.display_name }}</a>
                                </div>
                            </div>
                        % end
                        % if config.enable_blocks:
                            % if block:
                                <div class="section">
                                    % include('components/block_timeline', date=today)
                                </div>
                            % elif allocation:
                                % last_record = allocation.last_record
                                % if last_record and last_record.date.is_today:
                                    % last_block = last_record.block
                                    % if last_block:
                                        % end_time = last_block.get_end_time(date=today)
                                        % if end_time and end_time.is_later:
                                            <div class="section no-flex">
                                                % include('components/block_timeline', block=last_block, date=today)
                                            </div>
                                        % end
                                    % end
                                % end
                            % end
                        % end
                        % if position.timestamp:
                            <div class="row section">
                                <div class="name">Last Update</div>
                                <div id="timestamp"></div>
                                <script>
                                    updateTimestampFunctions.push(function(currentTime) {
                                        const difference = getDifference(currentTime, originalTimestamp + timestampOffset);
                                        document.getElementById("timestamp").innerHTML = difference;
                                    });
                                </script>
                            </div>
                        % end
                        <div class="row section">
                            <div class="name">System</div>
                            <div class="value">
                                <a href="{{ position.context.url() }}">{{ position.context }}</a>
                            </div>
                        </div>
                        % if position.context.config.show_occupancy:
                            <div class="row section">
                                <div class="name">Occupancy</div>
                                <div class="value">
                                    <div class="row gap-5 center">
                                        <div>{{ position.occupancy }}</div>
                                        % include('components/occupancy', occupancy=position.occupancy, size='large')
                                    </div>
                                </div>
                            </div>
                        % end
                        % if show_speed and position.speed is not None:
                            <div class="row section">
                                <div class="name">Speed</div>
                                <div class="value">{{ position.speed }} km/h</div>
                            </div>
                        % end
                        % if config.enable_blocks and block:
                            <div class="row section">
                                <div class="name">Block</div>
                                <div class="value">
                                    <a href="{{ block.url() }}">{{ block.id }}</a>
                                    % start_time = block.get_start_time(date=today).format_web(time_format)
                                    % end_time = block.get_end_time(date=today).format_web(time_format)
                                    % duration = block.get_duration(date=today)
                                    <span class="smaller-font">{{ start_time }} - {{ end_time }} ({{ duration }})</span>
                                </div>
                            </div>
                        % end
                        % if trip:
                            <div class="row section">
                                <div class="name">Trip</div>
                                <div class="value">
                                    % include('components/trip')
                                    % start_time = trip.start_time.format_web(time_format)
                                    % end_time = trip.end_time.format_web(time_format)
                                    <span class="smaller-font">{{ start_time }} - {{ end_time }} ({{ trip.duration }})</span>
                                </div>
                            </div>
                        % end
                        % if stop:
                            <div class="row section">
                                <div class="name">Next Stop</div>
                                <div class="value">
                                    % include('components/stop', show_number=False)
                                    % adherence = position.adherence
                                    % if adherence:
                                        <span class="smaller-font">{{ adherence.description }}</span>
                                    % end
                                </div>
                            </div>
                        % end
                    % else:
                        <div class="row section">
                            <div class="name">Last Seen</div>
                            <div class="value">
                                % if allocation:
                                    % if allocation.last_seen.is_today:
                                        <div>Today</div>
                                    % else:
                                        <div>{{ allocation.last_seen.format_long() }}</div>
                                        <div class="smaller-font">{{ allocation.last_seen.format_since() }}</div>
                                    % end
                                % else:
                                    <div class="lighter-text">Never</div>
                                % end
                            </div>
                        </div>
                        % if allocation:
                            <div class="row section">
                                <div class="name">System</div>
                                <div class="value">
                                    <a href="{{ allocation.context.url() }}">{{ allocation.context }}</a>
                                </div>
                            </div>
                        % end
                    % end
                </div>
            </div>
        </div>
        
        % if order:
            <div class="section">
                <div class="header" onclick="toggleSection(this)">
                    <h2>Details</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    <div class="info-box">
                        <div class="section">
                            % include('components/order_details')
                        </div>
                        % new_vehicle = vehicle.find_new()
                        % if new_vehicle and new_vehicle.agency.config.enabled:
                            <div class="row section">
                                <div class="name">Renumbered To</div>
                                <div class="value">
                                    <div class="row gap-5">
                                        % if new_vehicle.agency != vehicle.agency:
                                            % include('components/agency_logo', agency=new_vehicle.agency)
                                        % end
                                        % include('components/vehicle', vehicle=new_vehicle)
                                    </div>
                                </div>
                            </div>
                        % end
                        % old_vehicle = vehicle.find_old()
                        % if old_vehicle and old_vehicle.agency.config.enabled:
                            <div class="row section">
                                <div class="name">Renumbered From</div>
                                <div class="value">
                                    <div class="row gap-5">
                                        % if old_vehicle.agency != vehicle.agency:
                                            % include('components/agency_logo', agency=old_vehicle.agency)
                                        % end
                                        % include('components/vehicle', vehicle=old_vehicle)
                                    </div>
                                </div>
                            </div>
                        % end
                        % if model:
                            <div class="row section">
                                <div class="name">Vehicle Type</div>
                                <div class="value">{{ model.type }}</div>
                            </div>
                            % length = vehicle.length or model.length
                            % if length:
                                % units = vehicle.length_units or model.length_units
                                <div class="row section">
                                    <div class="name">Length</div>
                                    <div class="value">{{ length }} {{ units }}</div>
                                </div>
                            % end
                            % fuel = vehicle.fuel or model.fuel
                            % if fuel:
                                <div class="row section">
                                    <div class="name">Fuel Type</div>
                                    <div class="value">{{ fuel }}</div>
                                </div>
                            % end
                            % capacity = vehicle.capacity or model.capacity
                            % if capacity:
                                <div class="column gap-5 section">
                                    <div class="smaller-font lighter-text">Capacity</div>
                                    % for (capacity_type, capacity_count) in capacity.items():
                                        <div class="row">
                                            <div class="flex-1">{{ capacity_type }}</div>
                                            <div>{{ capacity_count }}</div>
                                        </div>
                                    % end
                                </div>
                            % end
                        % end
                        % if vehicle.amenities:
                            <div class="row section">
                                <div class="name">Amenities</div>
                                <div class="value">
                                    <div class="row gap-5 wrap justify-right">
                                        % for amenity in vehicle.amenities:
                                            <div class="tooltip-anchor amenity">
                                                % include('components/svg', name=f'amenities/{amenity.icon}')
                                                <div class="tooltip right">{{ amenity }}</div>
                                            </div>
                                        % end
                                    </div>
                                </div>
                            </div>
                        % end
                    </div>
                </div>
            </div>
        % end
    </div>
    
    <div class="container flex-3">
        % if position and upcoming_departures:
            <div class="section">
                <div class="header" onclick="toggleSection(this)">
                    <h2>Upcoming Stops</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    <div class="options-container">
                        <div class="option" onclick="toggleConnections()">
                            <div class="checkbox {{ 'selected' if show_connections else '' }}">
                                % include('components/svg', name='status/check')
                            </div>
                            <div>Show Connections</div>
                        </div>
                        <script>
                            function toggleConnections() {
                                storeCurrentScrollPosition();
                                window.location = "{{! context.url('fleet', vehicle, show_connections='false' if show_connections else 'true') }}";
                            }
                        </script>
                    </div>
                    % if show_help_text:
                        % if any(d.timepoint for d in upcoming_departures):
                            <p>Departures in <span class="timing-point">bold</span> are timing points.</p>
                        % end
                        % if position.adherence and position.adherence.value != 0 and not position.adherence.layover:
                            <p>Times in brackets are estimates based on current location.</p>
                        % end
                    % end
                    % has_other_routes = any(d.other_routes for d in upcoming_departures)
                    <div class="table-border-wrapper">
                        <table>
                            <thead>
                                <tr>
                                    <th>Time</th>
                                    <th>Stop</th>
                                    % if show_connections and has_other_routes:
                                        <th class="non-mobile">Connections</th>
                                    % end
                                </tr>
                            </thead>
                            <tbody>
                                % for departure in upcoming_departures[:5]:
                                    % include('components/upcoming_departure_row')
                                % end
                                % if len(upcoming_departures) > 5:
                                    <tr id="show-all-upcoming-stops-button" class="table-button" onclick="showAllUpcomingStops()">
                                        <td colspan="{{ '3' if has_other_routes else '2' }}">
                                            <div class="row justify-center">
                                                % include('components/svg', name='action/open')
                                                Show Full Schedule
                                            </div>
                                        </td>
                                    </tr>
                                    <tr class="display-none"></tr>
                                    % for departure in upcoming_departures[5:]:
                                        % include('components/upcoming_departure_row', hidden=True)
                                    % end
                                % end
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
            <script>
                function showAllUpcomingStops() {
                    document.getElementById("show-all-upcoming-stops-button").classList.add("display-none");
                    for (const element of document.getElementsByClassName("table-button-target")) {
                        element.classList.remove("display-none");
                    }
                }
            </script>
        % end
        <div class="section">
            <div class="header" onclick="toggleSection(this)">
                <h2>Recent History</h2>
                % include('components/toggle')
            </div>
            <div class="content">
                % if records:
                    % if any(r.warnings for r in records) and show_help_text:
                        <p>
                            <span>Entries with a</span>
                            <span class="record-warnings">
                                % include('components/svg', name='status/warning')
                            </span>
                            <span>may be accidental logins.</span>
                        </p>
                    % end
                    <div class="table-border-wrapper">
                        <table>
                            <thead>
                                <tr>
                                    <th>Date</th>
                                    <th class="desktop-only">System</th>
                                    % if config.enable_blocks:
                                        <th>Block</th>
                                        <th class="desktop-only">Routes</th>
                                    % else:
                                        <th>Routes</th>
                                    % end
                                    <th class="desktop-only">Start Time</th>
                                    <th class="desktop-only">End Time</th>
                                    <th class="no-wrap non-mobile">First Seen</th>
                                    <th class="no-wrap">Last Seen</th>
                                </tr>
                            </thead>
                            <tbody>
                                % last_date = None
                                % for record in records:
                                    % if not last_date or record.date.year != last_date.year or record.date.month != last_date.month:
                                        <tr class="header">
                                            <td colspan="8">{{ record.date.format_month() }}</td>
                                        </tr>
                                        <tr class="display-none"></tr>
                                    % end
                                    % last_date = record.date
                                    <tr>
                                        <td>
                                            <div class="column">
                                                {{ record.date.format_day() }}
                                                <span class="non-desktop smaller-font">{{ record.context }}</span>
                                            </div>
                                        </td>
                                        <td class="desktop-only">{{ record.context }}</td>
                                        % if config.enable_blocks:
                                            <td>
                                                <div class="column stretch">
                                                    <div class="row space-between">
                                                        % if record.is_available:
                                                            % block = record.block
                                                            <a href="{{ block.url() }}">{{ block.id }}</a>
                                                        % else:
                                                            <span>{{ record.block_id }}</span>
                                                        % end
                                                        % include('components/record_warnings')
                                                    </div>
                                                    <div class="non-desktop">
                                                        % include('components/route_list', routes=record.routes)
                                                    </div>
                                                </div>
                                            </td>
                                            <td class="desktop-only">
                                                % include('components/route_list', routes=record.routes)
                                            </td>
                                        % else:
                                            <td>
                                                % include('components/route_list', routes=record.routes)
                                            </td>
                                        % end
                                        <td class="desktop-only">{{ record.start_time.format_web(time_format) }}</td>
                                        <td class="desktop-only">{{ record.end_time.format_web(time_format) }}</td>
                                        <td class="non-mobile">{{ record.first_seen.format_web(time_format) }}</td>
                                        <td>{{ record.last_seen.format_web(time_format) }}</td>
                                    </tr>
                                % end
                            </tbody>
                        </table>
                    </div>
                % else:
                    <div class="placeholder">
                        <h3>This {{ str(vehicle.model_category).lower() }} doesn't have any recorded history</h3>
                        % if config.enable_realtime_trips:
                            <p>There are a few reasons why that might be the case:</p>
                            <ol>
                                <li>It may be operating in a transit system that doesn't currently provide realtime information</li>
                                <li>It may not have been in service since {{ province.site_name }} started recording {{ context.format_model_category().lower() }} history</li>
                                <li>It may not have functional tracking equipment installed</li>
                                % if model and model.type == ModelType.SHUTTLE_BUS:
                                    <li>It may be operating as a HandyDART vehicle, which is not available in realtime</li>
                                % end
                            </ol>
                            <p>Please check again later!</p>
                        % else:
                            <p>Realtime trip information is unavailable for this agency</p>
                        % end
                    </div>
                % end
            </div>
        </div>
    </div>
</div>
