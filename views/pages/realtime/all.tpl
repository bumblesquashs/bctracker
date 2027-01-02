
% rebase('base')

<div id="page-header">
    <h1>Realtime</h1>
    <h2>Currently active {{ context.format_model_category(2).lower() }}</h2>
    <div class="tab-button-bar">
        <span class="tab-button current">All {{ context.format_model_category(2) }}</span>
        <a href="{{ context.url('realtime', 'routes') }}" class="tab-button">By Route</a>
        <a href="{{ context.url('realtime', 'models') }}" class="tab-button">By Model</a>
        % if show_speed:
            <a href="{{ context.url('realtime', 'speed') }}" class="tab-button">By Speed</a>
        % else:
            <!-- Oh, hello there! It's cool to see buses grouped in different ways, but I recently watched the movie Speed (1994) starring Sandra Bullock and now I want to see how fast these buses are going... if only there was a way to see realtime info by "speed"... -->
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
    % available_agencies = sorted({p.vehicle.agency for p in positions})
    <div class="page-container">
        % if not context.agency and len(available_agencies) > 1:
            <div class="sidebar container flex-1">
                <div class="section closed">
                    <div class="header" onclick="toggleSection(this)">
                        <h2>Agencies</h2>
                        % include('components/toggle')
                    </div>
                    <div class="content">
                        <table>
                            <thead>
                                <tr>
                                    <th>Agency</th>
                                    % if config.enable_realtime_trips and show_nis:
                                        <th class="no-wrap align-right">In Service</th>
                                    % end
                                    <th class="align-right">Total</th>
                                </tr>
                            </thead>
                            <tbody>
                                % for agency in available_agencies:
                                    % agency_positions = [p for p in positions if p.vehicle.agency == agency]
                                    <tr>
                                        <td>
                                            <div class="row">
                                                % include('components/agency_logo')
                                                <a href="#{{ agency.id }}">{{ agency }}</a>
                                            </div>
                                        </td>
                                        % if config.enable_realtime_trips and show_nis:
                                            <td class="align-right">
                                                % if agency.config.enable_realtime_trips:
                                                    {{ sum(1 for p in agency_positions if p.trip) }}
                                                % else:
                                                    N/A
                                                % end
                                            </td>
                                        % end
                                        <td class="align-right">{{ len(agency_positions) }}</td>
                                    </tr>
                                % end
                                <tr class="header">
                                    <td>Total</td>
                                    % if show_nis:
                                        <td class="align-right">{{ sum(1 for p in positions if p.trip) }}</td>
                                    % end
                                    <td class="align-right">{{ len(positions) }}</td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        % end
        <div class="container flex-3">
            % for agency in available_agencies:
                % agency_orders = [o for o in orders if o.agency == agency]
                % agency_positions = [p for p in positions if p.vehicle.agency == agency]
                <div id="{{ agency.id }}" class="section">
                    % if len(available_agencies) > 1:
                        <div class="header" onclick="toggleSection(this)">
                            <h2 class="row">
                                % include('components/agency_logo')
                                {{ agency }}
                            </h2>
                            % include('components/toggle')
                        </div>
                    % end
                    <div class="content">
                        % known_positions = [p for p in agency_positions if p.vehicle.order_id]
                        % unknown_positions = sorted([p for p in agency_positions if not p.vehicle.order_id])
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
                                    % if unknown_positions:
                                        <tr class="header">
                                            <td colspan="6">
                                                <div class="row space-between">
                                                    <div>Unknown Year/Model</div>
                                                    <div>{{ len(unknown_positions) }}</div>
                                                </div>
                                            </td>
                                        </tr>
                                        <tr class="display-none"></tr>
                                        % for position in unknown_positions:
                                            % include('components/realtime_row', enable_blocks=agency.config.enable_blocks, enable_realtime_trips=agency.config.enable_realtime_trips)
                                        % end
                                    % end
                                    % for order in agency_orders:
                                        % order_positions = sorted([p for p in known_positions if p.vehicle.order_id == order.id])
                                        <tr class="header">
                                            <td colspan="6">
                                                <div class="row space-between">
                                                    <div class="row">
                                                        % include('components/livery_row', liveries=order.liveries)
                                                        {{! order }}
                                                    </div>
                                                    <div>{{ len(order_positions) }} / {{ len(order.vehicles) }}</div>
                                                </div>
                                            </td>
                                        </tr>
                                        <tr class="display-none"></tr>
                                        % for position in order_positions:
                                            % include('components/realtime_row', enable_blocks=agency.config.enable_blocks, enable_realtime_trips=agency.config.enable_realtime_trips)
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
        window.location = "{{ context.url('realtime', show_nis='false' if show_nis else 'true') }}"
    }
</script>
