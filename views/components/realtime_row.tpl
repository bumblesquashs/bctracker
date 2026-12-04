
% vehicle = position.vehicle
% trip = position.trip
% stop = position.stop

<tr>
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
            % if not context.system and not agency.default_system:
                <span class="non-desktop smaller-font">{{ position.context }}</span>
            % end
        </div>
    </td>
    % if not context.system and not agency.default_system:
        <td class="desktop-only">{{ position.context }}</td>
    % end
    % if enable_realtime_trips:
        % if trip:
            <td>
                <div class="column">
                    % include('components/headsign', departure=position.departure)
                    <div class="mobile-only smaller-font">
                        Trip:
                        % include('components/trip', include_tooltip=False)
                    </div>
                    % if stop:
                        <div class="non-desktop smaller-font">
                            <span class="align-middle">Next Stop:</span>
                            % include('components/stop')
                        </div>
                    % end
                </div>
            </td>
            % if enable_blocks:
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
            <td colspan="{{ '3' if enable_blocks else '2' }}">
                <div class="column">
                    <div class="lighter-text">Not In Service</div>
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
    % end
</tr>
