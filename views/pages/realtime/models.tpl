
% rebase('base')

<div id="page-header">
    <h1>Realtime</h1>
    <h2>Currently active {{ context.format_model_category(2).lower() }}</h2>
    <div class="tab-button-bar">
        <a href="{{ context.url('realtime') }}" class="tab-button">All {{ context.format_model_category(2) }}</a>
        <a href="{{ context.url('realtime', 'routes') }}" class="tab-button">By Route</a>
        <span class="tab-button current">By Model</span>
        % if show_speed:
            <a href="{{ context.url('realtime', 'speed') }}" class="tab-button">By Speed</a>
        % else:
            <!-- Oh, hello there! It's cool to see buses grouped in different ways, but I recently watched the movie Speed (1994) starring Keanu Reeves and now I want to see how fast these buses are going... if only there was a way to see realtime info by "speed"... -->
        % end
    </div>
</div>

% if config.enable_realtime_trips:
    <div class="options-container">
        <div class="option" onclick="toggleNISVehicles()">
            <div id="show-nis-checkbox" class="checkbox {{ 'selected' if show_nis else '' }}">
                % include('components/svg', name='status/check')
            </div>
            <div>Show NIS {{ context.format_model_category(2) }}</div>
        </div>
    </div>
% end

% if positions:
    % all_available_agencies = {p.vehicle.agency for p in positions}
    % models = sorted({p.vehicle.model for p in positions if p.vehicle.model})
    % model_types = sorted({m.type for m in models})
    <div class="page-container">
        <div class="sidebar container flex-1">
            <div class="section closed">
                <div class="header" onclick="toggleSection(this)">
                    <h2>Statistics</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    <table>
                        <thead>
                            <tr>
                                <th>Model</th>
                                % if config.enable_realtime_trips and show_nis:
                                    <th class="no-wrap align-right">In Service</th>
                                % end
                                <th class="align-right">Total</th>
                            </tr>
                        </thead>
                        <tbody>
                            % for type in model_types:
                                % type_positions = [p for p in positions if p.vehicle.model and p.vehicle.model.type == type]
                                <tr class="header">
                                    <td>{{ type }}</td>
                                    % if config.enable_realtime_trips and show_nis:
                                        % type_enable_realtime_trips = any([p.context.config.enable_realtime_trips for p in type_positions])
                                        <td class="align-right">
                                            % if type_enable_realtime_trips:
                                                {{ sum(1 for p in type_positions if p.trip) }}
                                            % else:
                                                N/A
                                            % end
                                        </td>
                                    % end
                                    <td class="align-right">{{ len(type_positions) }}</td>
                                </tr>
                                <tr class="display-none"></tr>
                                % type_models = [m for m in models if m.type == type]
                                % for model in type_models:
                                    % model_positions = [p for p in type_positions if p.vehicle.model == model]
                                    <tr>
                                        <td><a href="#{{ model.id }}">{{! model }}</a></td>
                                        % if config.enable_realtime_trips and show_nis:
                                            % model_enable_realtime_trips = any([p.context.config.enable_realtime_trips for p in model_positions])
                                            <td class="align-right">
                                                % if model_enable_realtime_trips:
                                                    {{ sum(1 for p in model_positions if p.trip) }}
                                                % else:
                                                    N/A
                                                % end
                                            </td>
                                        % end
                                        <td class="align-right">{{ len(model_positions) }}</td>
                                    </tr>
                                % end
                            % end
                            <tr class="header">
                                <td>Total</td>
                                % if config.enable_realtime_trips and show_nis:
                                    <td class="align-right">{{ sum(1 for p in positions if p.trip) }}</td>
                                % end
                                <td class="align-right">{{ len(positions) }}</td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
        <div class="container flex-3">
            % for type in model_types:
                % type_models = [m for m in models if m.type == type]
                <div class="section">
                    <div class="header" onclick="toggleSection(this)">
                        <h2>{{ type }}</h2>
                        % include('components/toggle')
                    </div>
                    <div class="content">
                        <div class="container">
                            % for model in type_models:
                                % model_positions = sorted([p for p in positions if p.vehicle.model and p.vehicle.model == model])
                                % model_order_ids = {p.vehicle.order_id for p in model_positions}
                                % model_orders = [o for o in orders if o.id in model_order_ids]
                                <div id="{{ model.id }}" class="section">
                                    <div class="header" onclick="toggleSection(this)">
                                        <h3>{{! model }}</h3>
                                        % include('components/toggle')
                                    </div>
                                    <div class="content">
                                        <div class="container">
                                            % available_agencies = sorted({o.agency for o in model_orders})
                                            % for agency in available_agencies:
                                                % agency_orders = [o for o in model_orders if o.agency == agency]
                                                % agency_positions = [p for p in model_positions if p.vehicle.agency == agency]
                                                <div class="section">
                                                    % if len(all_available_agencies) > 1:
                                                        <div class="header" onclick="toggleSection(this)">
                                                            <h4 class="row">
                                                                % include('components/agency_logo')
                                                                {{ agency }}
                                                            </h4>
                                                            % include('components/toggle')
                                                        </div>
                                                    % end
                                                    <div class="content">
                                                        <div class="table-border-wrapper">
                                                            <table>
                                                                <thead>
                                                                    <tr>
                                                                        <th>{{ agency.context.format_model_category() }}</th>
                                                                        % if not context.system and not agency.default_system:
                                                                            <th class="desktop-only">System</th>
                                                                        % end
                                                                        % if agency.config.enable_realtime_trips:
                                                                            <th>Headsign</th>
                                                                            % if agency.config.enable_blocks:
                                                                                <th class="non-mobile">Block</th>
                                                                            % end
                                                                            <th class="non-mobile">Trip</th>
                                                                            <th class="desktop-only">Next Stop</th>
                                                                        % end
                                                                    </tr>
                                                                </thead>
                                                                <tbody>
                                                                    % for order in agency_orders:
                                                                        % order_positions = [p for p in agency_positions if p.vehicle.order_id == order.id]
                                                                        <tr class="header">
                                                                            <td colspan="6">
                                                                                <div class="row space-between">
                                                                                    <div class="row">
                                                                                        % include('components/livery_row', liveries=order.liveries)
                                                                                        {{ order.years_string }}
                                                                                    </div>
                                                                                    <div>{{ len(order_positions) }} / {{ len(order.vehicles) }}</div>
                                                                                </div>
                                                                            </td>
                                                                        </tr>
                                                                        <tr class="display-none"></tr>
                                                                        % for position in order_positions:
                                                                            % include('components/realtime_row', position=position, enable_blocks=agency.config.enable_blocks, enable_realtime_trips=agency.config.enable_realtime_trips)
                                                                        % end
                                                                    % end
                                                                </tbody>
                                                            </table>
                                                        </div>
                                                    </div>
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
            
            % unknown_positions = sorted([p for p in positions if not p.vehicle.order_id])
            % if unknown_positions:
                <div class="section">
                    <div class="header" onclick="toggleSection(this)">
                        <h2>Unknown Year/Model</h2>
                        % include('components/toggle')
                    </div>
                    <div class="content">
                        <div class="container">
                            % available_agencies = sorted({o.agency for o in model_orders})
                            % for agency in available_agencies:
                                % agency_positions = [p for p in unknown_positions if p.vehicle.agency == agency]
                                <div class="section">
                                    % if len(all_available_agencies) > 1:
                                        <div class="header" onclick="toggleSection(this)">
                                            <h4 class="row">
                                                % include('components/agency_logo')
                                                {{ agency }}
                                            </h4>
                                            % include('components/toggle')
                                        </div>
                                    % end
                                    <div class="content">
                                        <table>
                                            <thead>
                                                <tr>
                                                    <th>{{ context.format_model_category() }}</th>
                                                    % if not context.system and not agency.default_system:
                                                        <th class="desktop-only">System</th>
                                                    % end
                                                    % if agency.config.enable_realtime_trips:
                                                        <th>Headsign</th>
                                                        % if config.enable_blocks:
                                                            <th class="non-mobile">Block</th>
                                                        % end
                                                        <th class="non-mobile">Trip</th>
                                                        <th class="desktop-only">Next Stop</th>
                                                    % end
                                                </tr>
                                            </thead>
                                            <tbody>
                                                % for position in agency_positions:
                                                    % include('components/realtime_row', position=position, enable_blocks=agency.config.enable_blocks, enable_realtime_trips=agency.config.enable_realtime_trips)
                                                % end
                                            </tbody>
                                        </table>
                                    </div>
                                </div>
                            % end
                        </div>
                    </div>
                </div>
            % end
        </div>
    </div>
    
    % include('components/top_button')
% else:
    <div class="placeholder">
        % if not context.agency:
            % if show_nis:
                <h3>There are no {{ context.format_model_category(0).lower() }} out right now</h3>
                <p>
                    At least some transit service is typically running at any given time, unless the world has ended.
                    If you look out your window and the sun still is shining, there may be an issue getting up-to-date info.
                </p>
                <p>Please check again later!</p>
            % else:
                <h3>There are no {{ context.format_model_category(0).lower() }} in service right now</h3>
                <p>You can see all active {{ context.format_model_category(2).lower() }}, including ones not in service, by selecting the <b>Show NIS {{ context.format_model_category(2) }}</b> checkbox.</p>
            % end
        % elif not config.realtime_enabled:
            <h3>{{ context }} realtime information is not supported</h3>
            <p>You can browse schedule data using the links above, or choose a different system.</p>
            <div class="non-desktop">
                % include('components/systems')
            </div>
        % elif not context.realtime_loaded:
            <h3>{{ context }} realtime information is unavailable</h3>
            <p>System data is currently loading and will be available soon.</p>
        % elif config.realtime_ais and not config.realtime_url:
            <h3>Ferry tracking is unavailable</h3>
            <p>
                Our AIS data source has unfortunately shut down.
                We're hoping to find a replacement soon, so please check again later!
            </p>
        % elif not show_nis:
            <h3>There are no {{ context }} {{ context.format_model_category(0).lower() }} in service right now</h3>
            <p>You can see all active {{ context.format_model_category(2).lower() }}, including ones not in service, by selecting the <b>Show NIS {{ context.format_model_category(2) }}</b> checkbox.</p>
        % else:
            <h3>There are no {{ context }} {{ context.format_model_category(0).lower() }} out right now</h3>
            <p>Please check again later!</p>
        % end
    </div>
% end

<script>
    function toggleNISVehicles() {
        storeCurrentScrollPosition();
        window.location = "{{ context.url('realtime', 'models', show_nis='false' if show_nis else 'true') }}"
    }
</script>
