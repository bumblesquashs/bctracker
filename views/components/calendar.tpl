
% import json

% selected_date = get('selected_date', today)

<div id="calendar">
    <div class="header">
        <div class="icon button" onclick="previousMonth()">
            % include('components/svg', name='paging/left')
        </div>
        <div class="column center">
            <div id="calendar-month"></div>
            % if date_path:
                <a class="smaller-font" href="{{ context.url(date_path, today, **schedule_path_args) }}">Go to Today</a>
            % end
        </div>
        <div class="icon button" onclick="nextMonth()">
            % include('components/svg', name='paging/right')
        </div>
    </div>
    <div id="calendar-labels">
        <div class="flex-1">Sun</div>
        <div class="flex-1">Mon</div>
        <div class="flex-1">Tue</div>
        <div class="flex-1">Wed</div>
        <div class="flex-1">Thu</div>
        <div class="flex-1">Fri</div>
        <div class="flex-1">Sat</div>
    </div>
    <div id="calendar-grid">
        
    </div>
</div>

<script>
    const monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    
    const selectedDate = parseDate("{{ selected_date.format_db() }}");
    const today = parseDate("{{ today.format_db() }}");
    const startDate = parseDate("{{ sheet.schedule.date_range.start.format_db() }}");
    const endDate = parseDate("{{ sheet.schedule.date_range.end.format_db() }}");
    const dates = new Set(JSON.parse('{{! json.dumps([d.format_db() for d in sheet.schedule.dates]) }}'));
    
    const enableLinks = "{{ date_path }}" !== "";
    const pathArgs = JSON.parse('{{! json.dumps(schedule_path_args) }}');
    
    let month = selectedDate.getMonth();
    let year = selectedDate.getFullYear();
    
    function updateCalendar() {
        document.getElementById("calendar-month").innerHTML = monthNames[month] + " " + year;
        
        const gridElement = document.getElementById("calendar-grid");
        gridElement.innerHTML = "";
        let date = new Date(year, month, 1);
        for (i = 0; i < date.getDay(); i++) {
            gridElement.appendChild(document.createElement("div"));
        }
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        for (i = 0; i < daysInMonth; i++) {
            const day = i + 1;
            const date = new Date(year, month, day);
            const inRange = startDate.getTime() <= date.getTime() && date.getTime() <= endDate.getTime();
            
            let dateElement;
            if (enableLinks && inRange) {
                dayElement = document.createElement("a");
                dayElement.href = getURL(currentAgencyID, currentSystemID, "{{ date_path }}/" + formatDate(date), pathArgs);
            } else {
                dayElement = document.createElement("div");
            }
            dayElement.className = "day";
            dayElement.innerHTML = "" + day;
            if (date.getTime() === today.getTime()) {
                dayElement.classList.add("today");
            }
            if (date.getTime() === selectedDate.getTime()) {
                dayElement.classList.add("selected");
            }
            if (inRange) {
                if (dates.has(formatDate(date))) {
                    dayElement.classList.add("normal-service");
                } else {
                    dayElement.classList.add("no-service");
                }
            } else {
                dayElement.classList.add("unavailable");
            }
            gridElement.appendChild(dayElement);
        }
    }
    
    function parseDate(dateString) {
        const year = parseInt(dateString.substring(0, 4));
        const month = parseInt(dateString.substring(5, 7));
        const day = parseInt(dateString.substring(8, 10));
        
        return new Date(year, month - 1, day);
    }
    
    function formatDate(date) {
        const year = date.getFullYear();
        const month = date.getMonth() + 1;
        const day = date.getDate();
        const formattedMonth = (month > 9 ? "" : "0") + month;
        const formattedDay = (day > 9 ? "" : "0") + day;
        
        return [year, formattedMonth, formattedDay].join('-');
    };
    
    function previousMonth() {
        if (month === 0) {
            month = 11;
            year -= 1;
        } else {
            month -= 1;
        }
        updateCalendar();
    }
    
    function nextMonth() {
        if (month === 11) {
            month = 0;
            year += 1;
        } else {
            month += 1;
        }
        updateCalendar();
    }
    
    updateCalendar();
</script>
