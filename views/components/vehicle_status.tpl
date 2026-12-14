
% new_vehicle = vehicle.find_new()

% if new_vehicle and new_vehicle.agency.config.enabled:
    % if new_vehicle.agency == vehicle.agency:
        % include('components/status', icon='number', status_class='renumbered', tooltip=f'Renumbered to {new_vehicle}')
    % else:
        % include('components/status', icon='number', status_class='renumbered', tooltip=f'Renumbered to {new_vehicle.agency} {new_vehicle}')
    % end
% elif defined('allocation') and allocation:
    % show_transferred = get('show_transferred', False)
    % show_inactive = get('show_inactive', True)
    % if show_transferred and not allocation.active:
        % include('components/status', icon='transfer', tooltip='Transferred')
    % elif show_inactive and allocation.inactive_status_class:
        % include('components/status', icon='calendar', status_class=allocation.inactive_status_class, tooltip=f'Last tracked {allocation.last_date.format_since()}')
    % end
% else:
    % include('components/status', icon='not-tracked', status_class='not-tracked', tooltip='Never tracked')
% end
