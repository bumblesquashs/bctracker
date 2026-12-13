
% import calendar

% schedule_path = get('schedule_path')
% schedule_path_args = get('schedule_path_args', {})
% date_path = get('date_path', schedule_path)

% has_normal_service = any(s.has_normal_service for s in sheets)
% has_modified_service = any(s.has_modified_service for s in sheets)
% has_no_service = any(s.has_no_service for s in sheets)

<div class="sheet-list">
    % if (has_normal_service or has_modified_service or has_no_service) and show_help_text:
        <div class="legend">
            % if has_normal_service:
                <div class="row gap-5">
                    <div class="icon normal-service"></div>
                    <div>Normal Service</div>
                </div>
            % end
            % if has_modified_service:
                <div class="row gap-5">
                    <div class="icon modified-service"></div>
                    <div>Modified Service</div>
                </div>
            % end
            % if has_no_service:
                <div class="row gap-5">
                    <div class="icon no-service"></div>
                    <div>No Service</div>
                </div>
            % end
        </div>
    % end
    % if config.enable_sheets:
        <div class="column gap-10">
            % for (i, sheet) in enumerate(sheets):
                % schedule = sheet.schedule
                % dates = schedule.exceptions.union(sheet.modifications)
                % if not schedule.is_special or dates:
                    <div class="sheet">
                        % if not schedule.is_special:
                            <div class="title">{{ schedule.date_range }}</div>
                            % include('components/weekdays', path_suffix='' if i == 0 else str(i + 1))
                        % end
                        % if dates:
                            <div class="dates">
                                % for (year, month) in sorted({(d.year, d.month) for d in dates}):
                                    % month_dates = sorted({d for d in dates if d.month == month and d.year == year})
                                    <div class="month {{ 'title' if schedule.is_special else '' }}">
                                        % if year == today.year:
                                            <div class="name">{{ calendar.month_name[month] }}</div>
                                        % else:
                                            <div class="name">{{ calendar.month_name[month] }} {{ year }}</div>
                                        % end
                                        % for date in month_dates:
                                            % status = sheet.get_date_status(date)
                                            % if schedule_path:
                                                <a class="date {{ status }}" href="{{ context.url(date_path, date, **schedule_path_args) }}">{{ date.day }}</a>
                                            % else:
                                                <span class="date {{ status }}">{{ date.day }}</span>
                                            % end
                                        % end
                                    </div>
                                % end
                            </div>
                        % end
                    </div>
                % end
            % end
        </div>
    % else:
        % include('components/calendar', sheet=sheets[0])
    % end
    % if schedule_path and show_help_text:
        <div class="footer">
            % if config.enable_sheets:
                Click on a weekday or date to jump to the schedule for that day
            % else:
                Click on a date to jump to the schedule for that day
            % end
        </div>
    % end
</div>
