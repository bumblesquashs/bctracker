
% rebase('base')

<div id="page-header">
    <h1>Realtime</h1>
    <h2>Currently active {{ context.format_model_category(2).lower() }}</h2>
    <div class="tab-button-bar">
        <a href="{{ context.url('realtime') }}" class="tab-button">All {{ context.format_model_category(2) }}</a>
        <a href="{{ context.url('realtime', 'routes') }}" class="tab-button">By Route</a>
        <a href="{{ context.url('realtime', 'models') }}" class="tab-button">By Model</a>
        <span class="tab-button current">By Speed</span>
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
    <div class="table-border-wrapper">
        <table>
            <thead>
                <tr>
                    <th>{{ context.format_model_category() }}</th>
                    <th class="desktop-only">Model</th>
                    % if not context.system:
                        <th class="desktop-only">System</th>
                    % end
                    % if config.enable_realtime_trips:
                        <th class="desktop-only">Speed</th>
                        <th>Headsign</th>
                        % if config.enable_blocks:
                            <th class="non-mobile">Block</th>
                        % end
                        <th class="non-mobile">Trip</th>
                        <th class="desktop-only">Next Stop</th>
                    % else:
                        <th>Speed</th>
                    % end
                </tr>
            </thead>
            <tbody>
                % last_speed = None
                % for position in sorted(positions, key=lambda p: p.speed, reverse=True):
                    % vehicle = position.vehicle
                    % trip = position.trip
                    % stop = position.stop
                    % same_speed = not last_speed or position.speed // 10 == last_speed
                    % last_speed = position.speed // 10
                    <tr class="{{'' if same_speed else 'divider'}}">
                        <td>
                            <div class="column">
                                <div class="row">
                                    % include('components/vehicle')
                                    <div class="row gap-5">
                                        % if position.context.config.show_occupancy:
                                            % include('components/occupancy', occupancy=position.occupancy, show_tooltip=True)
                                        % end
                                        % include('components/adherence', adherence=position.adherence)
                                    </div>
                                </div>
                                <span class="non-desktop smaller-font">
                                    % include('components/year_model', year_model=vehicle.year_model)
                                </span>
                            </div>
                        </td>
                        <td class="desktop-only">
                            % include('components/year_model', year_model=vehicle.year_model)
                        </td>
                        % if not context.system:
                            <td class="desktop-only">{{ position.context }}</td>
                        % end
                        % if config.enable_realtime_trips:
                            <td class="desktop-only no-wrap">{{ position.speed }} km/h</td>
                            % if position.context.config.enable_realtime_trips:
                                % if trip:
                                    <td>
                                        <div class="column">
                                            % include('components/headsign', departure=position.departure)
                                            <span class="non-desktop smaller-font no-wrap">{{ position.speed }} km/h</span>
                                            <div class="mobile-only smaller-font">
                                                Trip:
                                                % include('components/trip')
                                            </div>
                                            % if stop:
                                                <div class="non-desktop smaller-font">
                                                    <span class="align-middle">Next Stop:</span>
                                                    % include('components/stop')
                                                </div>
                                            % end
                                        </div>
                                    </td>
                                    % if config.enable_blocks:
                                        % block = trip.block
                                        <td class="non-mobile">
                                            % if block:
                                                <a href="{{ block.url() }}">{{ block.id }}</a>
                                            % end
                                        </td>
                                    % end
                                    <td class="non-mobile">
                                        % include('components/trip')
                                    </td>
                                % else:
                                    <td colspan="{{ '3' if config.enable_blocks else '2' }}">
                                        <div class="column">
                                            <span class="lighter-text">Not In Service</span>
                                            <span class="non-desktop smaller-font no-wrap">{{ position.speed }} km/h</span>
                                            % if stop:
                                                <div class="non-desktop smaller-font">
                                                    <span class="align-middle">Next Stop:</span>
                                                    % include('components/stop')
                                                </div>
                                            % end
                                        </div>
                                    </td>
                                % end
                                <td class="desktop-only">
                                    % include('components/stop')
                                </td>
                            % else:
                                <td colspan="{{ '4' if config.enable_blocks else '3' }}">{{ position.speed }} km/h</td>
                            % end
                        % else:
                            <td class="no-wrap">{{ position.speed }} km/h</td>
                        % end
                    </tr>
                % end
            </tbody>
        </table>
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
        window.location = "{{ context.url('realtime', 'speed', show_nis='false' if show_nis else 'true') }}"
    }
</script>
