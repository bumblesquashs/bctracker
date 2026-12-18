
% from datetime import timedelta

% rebase('base')

<div id="page-header">
    <h1>System Health</h1>
</div>

<div class="column">
    <p>Information on this page is not guaranteed to be accurate.</p>
    <p>Broken or inactive tracking equipment, limited block history, and many other factors can impact statistics.</p>
    <b>Use at your own risk!</b>
</div>

% if context.config.realtime_enabled:
    <div class="page-container">
        <div class="sidebar container flex-1">
            <div class="section">
                <div class="header" onclick="toggleSection(this)">
                    <h2>Online {{ context.format_model_category(2) }}</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    <div class="info-box">
                        % if context.config.enable_realtime_trips:
                            <div class="section row">
                                <div class="title">In Service</div>
                                <div class="value">{{ sum(1 for p in positions if p.trip) }}</div>
                            </div>
                        % end
                        <div class="section row">
                            <div class="title">Total</div>
                            <div class="value">{{ len(positions) }}</div>
                        </div>
                        % if average_adherence:
                            <div class="section row">
                                <div class="title">On-Time Average</div>
                                <div class="value">
                                    % include('components/adherence', adherence=average_adherence, size='large')
                                </div>
                            </div>
                        % end
                    </div>
                </div>
            </div>
            <div class="section">
                <div class="header" onclick="toggleSection(this)">
                    <h2>All Recorded {{ context.format_model_category(2) }}</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    <div class="info-box">
                        % def count_vehicles(days: int):
                            % date = today - timedelta(days=days)
                            % return sum(1 for a in allocations if a.last_date > date)
                        % end
                        % today_vehicles = count_vehicles(1)
                        % week_vehicles = count_vehicles(7)
                        % month_vehicles = count_vehicles(30)
                        % quarter_vehicles = count_vehicles(90)
                        % year_vehicles = count_vehicles(365)
                        <div class="section row">
                            <div class="title">Today</div>
                            <div class="value">{{ today_vehicles }}</div>
                        </div>
                        <div class="section row">
                            <div class="title">Last Week</div>
                            <div class="value">{{ week_vehicles }}</div>
                        </div>
                        <div class="section row">
                            <div class="title">Last Month</div>
                            <div class="value">{{ month_vehicles }}</div>
                        </div>
                        <div class="section row">
                            <div class="title">Last 3 Months</div>
                            <div class="value">{{ quarter_vehicles }}</div>
                        </div>
                        <div class="section row">
                            <div class="title">Last Year</div>
                            <div class="value">{{ year_vehicles }}</div>
                        </div>
                        <div class="section row">
                            <div class="title">All Time</div>
                            <div class="value">{{ len(allocations) }}</div>
                        </div>
                        <div class="section row">
                            <div class="titl column">
                                <div>Approximate Availability</div>
                                <div class="smaller-font lighter-text">Based on recent {{ context.format_model_category(1).lower() }} counts</div>
                            </div>
                            <div class="value">
                                % active_vehicles = int((week_vehicles + month_vehicles) / 2)
                                % available_vehicles = int((quarter_vehicles + year_vehicles) / 2)
                                % include('components/percentage', numerator=active_vehicles, denominator=available_vehicles, low_cutoff=80, high_cutoff=90, accuracy=0, show_percentage=True)
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
        
        <div class="container flex-3">
            <div class="section">
                <div class="header" onclick="toggleSection(this)">
                    <h2>History</h2>
                    % include('components/toggle')
                </div>
                <div class="content">
                    % if context.config.enable_realtime_trips:
                        % if show_help_text:
                            <p>Today's score may be inaccurate until the end of the day.</p>
                        % end
                        <div class="container inline">
                            % for system in history_systems:
                                % system_data = data_by_system[system]
                                % records_by_date = system_data['records']
                                % blocks = system_data['blocks']
                                <div class="section">
                                    % if len(history_systems) > 1:
                                        <div class="header" onclick="toggleSection(this)">
                                            <h3 class="row">
                                                % include('components/agency_logo', agency=system.agency)
                                                {{ system }}
                                            </h3>
                                            % include('components/toggle')
                                        </div>
                                    % end
                                    <div class="content">
                                        <div class="table-border-wrapper">
                                            <table>
                                                <thead>
                                                    <tr>
                                                        <th>Date</th>
                                                        <th>{{ system.context.format_model_category(2) }}</th>
                                                        % if system.config.enable_blocks:
                                                            <th>Blocks</th>
                                                            <th>Score</th>
                                                        % end
                                                    </tr>
                                                </thead>
                                                <tbody>
                                                    % last_date = None
                                                    % dates = sorted(records_by_date.keys(), reverse=True)
                                                    % for date in dates:
                                                        % if not last_date or date.year != last_date.year or date.month != last_date.month:
                                                            <tr class="header">
                                                                <td colspan="4">{{ date.format_month() }}</td>
                                                                <tr class="display-none"></tr>
                                                            </tr>
                                                        % end
                                                        % last_date = date
                                                        % records = records_by_date[date]
                                                        % vehicles_count = len({r.vehicle for r in records})
                                                        <tr>
                                                            <td>{{ date.format_day() }}</td>
                                                            <td>{{ vehicles_count }}</td>
                                                            % if system.config.enable_blocks:
                                                                % recorded_blocks_count = len({r.block_id for r in records})
                                                                % date_blocks_count = sum(1 for b in blocks if date in b.schedule)
                                                                % if date_blocks_count == 0:
                                                                    <td colspan="2">{{ recorded_blocks_count }}</td>
                                                                % else:
                                                                    <td>{{ recorded_blocks_count }} / {{ date_blocks_count }}</td>
                                                                    <td>
                                                                        % include('components/percentage', numerator=recorded_blocks_count, denominator=date_blocks_count, low_cutoff=80, high_cutoff=95, accuracy=1, show_percentage=True)
                                                                    </td>
                                                                % end
                                                            % end
                                                        </tr>
                                                    % end
                                                </tbody>
                                            </table>
                                        </div>
                                    </div>
                                </div>
                            % end
                        </div>
                    % else:
                        <div class="placeholder">
                            <h3>{{ context }} history is unavailable</h3>
                        </div>
                    % end
                </div>
            </div>
        </div>
    </div>
% else:
    <div class="placeholder">
        <h3>{{ context }} realtime information is not supported</h3>
        <p>You can browse schedule data using the links above, or choose a different system.</p>
        <div class="non-desktop">
            % include('components/systems')
        </div>
    </div>
% end
