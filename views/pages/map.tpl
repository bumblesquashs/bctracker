
% import json

% rebase('base')

% include('components/svg_script', name='fish')
% include('components/svg_script', name='snail')
% include('components/svg_script', name='occupancy/no-people')
% include('components/svg_script', name='occupancy/one-person')
% include('components/svg_script', name='occupancy/two-people')
% include('components/svg_script', name='occupancy/three-people')

<div id="page-header">
    <div class="row">
        <h1 class="flex-1">Map</h1>
        % if config.realtime_enabled:
            % include('components/settings_toggle')
        % end
    </div>
</div>

<div id="no-vehicles-message" class="{{ 'display-none' if positions else '' }} column">
    % if not config.realtime_enabled:
        <i>{{ context }} realtime information is not supported.</i>
        <i>See the routes map <a href="{{ context.url('routes/map') }}">here</a></i>
    % elif config.realtime_ais and not config.realtime_url:
        <i>Ferry tracking is currently unavailable</i>
        <i>See the routes map <a href="{{ context.url('routes/map') }}">here</a></i>
    % elif context.system:
        <i>There are no {{ context }} {{ context.format_model_category(0).lower() }} out right now</i>
    % else:
        <i>There are no {{ context.format_model_category(0).lower() }} out right now</i>
    % end
</div>

% if config.realtime_enabled:
    <div id="settings" class="container collapsed">
        <div class="section">
            <div class="header">
                <h3>Options</h3>
            </div>
            <div class="content">
                <div class="options-container">
                    <div class="option" onclick="toggleAutomaticRefresh()">
                        <div id="auto-refresh-checkbox" class="checkbox {{ 'selected' if auto_refresh else '' }}">
                            % include('components/svg', name='status/check')
                        </div>
                        <span>Automatically Refresh</span>
                    </div>
                    <div class="option" onclick="toggleRouteLines()">
                        <div id="show-route-lines-checkbox" class="checkbox {{ 'selected' if show_route_lines else '' }}">
                            % include('components/svg', name='status/check')
                        </div>
                        <span>Show Route Lines</span>
                    </div>
                    <div class="option" onclick="toggleStops()">
                        <div id="show-stops-checkbox" class="checkbox {{ 'selected' if show_stops else '' }}">
                            % include('components/svg', name='status/check')
                        </div>
                        <span>Show Stops</span>
                    </div>
                    <div class="option" onclick="toggleNISVehicles()">
                        <div id="show-nis-checkbox" class="checkbox {{ 'selected' if show_nis else '' }}">
                            % include('components/svg', name='status/check')
                        </div>
                        <span>Show NIS {{ context.format_model_category(2) }}</span>
                    </div>
                </div>
            </div>
        </div>
        <div class="section">
            <div class="header">
                <h3>Icon Style</h3>
            </div>
            <div class="content">
                <div class="options-container">
                    <div class="option" onclick="setVehicleMarkerStyle('default')">
                        <div id="vehicle-marker-style-default" class="radio-button {{ 'selected' if not vehicle_marker_style or vehicle_marker_style == 'default' else '' }}"></div>
                        <div>Default</div>
                    </div>
                    <div class="option" onclick="setVehicleMarkerStyle('vehicle-type')">
                        <div id="vehicle-marker-style-vehicle-type" class="radio-button {{ 'selected' if vehicle_marker_style == 'vehicle-type' else '' }}"></div>
                        <div>Vehicle Type</div>
                    </div>
                    <div class="option" onclick="setVehicleMarkerStyle('mini')">
                        <div id="vehicle-marker-style-mini" class="radio-button {{ 'selected' if vehicle_marker_style == 'mini' else '' }}"></div>
                        <div>Mini</div>
                    </div>
                    <div class="option" onclick="setVehicleMarkerStyle('route')">
                        <div id="vehicle-marker-style-route" class="radio-button {{ 'selected' if vehicle_marker_style == 'route' else '' }}"></div>
                        <div>Route Number</div>
                    </div>
                    <div class="option" onclick="setVehicleMarkerStyle('adherence')">
                        <div id="vehicle-marker-style-adherence" class="radio-button {{ 'selected' if vehicle_marker_style == 'adherence' else '' }}"></div>
                        <div>Schedule Adherence</div>
                    </div>
                    <div class="option" onclick="setVehicleMarkerStyle('occupancy')">
                        <div id="vehicle-marker-style-occupancy" class="radio-button {{ 'selected' if vehicle_marker_style == 'occupancy' else '' }}"></div>
                        <div>Occupancy</div>
                    </div>
                    % if show_speed:
                        <div class="option" onclick="setVehicleMarkerStyle('speed')">
                            <div id="vehicle-marker-style-speed" class="radio-button {{ 'selected' if vehicle_marker_style == 'speed' else '' }}"></div>
                            <div>Speed</div>
                        </div>
                    % end
                    % if vehicle_marker_style == 'livery':
                        <div class="option" onclick="setVehicleMarkerStyle('livery')">
                            <div id="vehicle-marker-style-livery" class="radio-button {{ 'selected' if vehicle_marker_style == 'livery' else '' }}"></div>
                            <div>Livery</div>
                        </div>
                    % end
                </div>
            </div>
        </div>
    </div>
% end

% if stop_area:
    <script>
        const initialArea = new Area("{{ stop_area.min_lat }}", "{{ stop_area.max_lat }}", "{{ stop_area.min_lon }}", "{{ stop_area.max_lon }}");
        const initialTopPadding = window.screen.width > 1000 ? 100 : 200;
        const initialLeftPadding = window.screen.width > 1000 ? 400 : 100;
        map.getView().fit(ol.proj.transformExtent(initialArea.box, ol.proj.get("EPSG:4326"), ol.proj.get("EPSG:3857")), {
            padding: [initialTopPadding, 100, 100, initialLeftPadding]
        });
    </script>
% end

<script>
    let positions = JSON.parse('{{! json.dumps([p.get_json() for p in positions]) }}');
    let currentShapeIDs = [];
    let routeLayers = {};
    let automaticRefresh = "{{ auto_refresh }}" !== "False";
    let showRouteLines = "{{ show_route_lines }}" !== "False";
    let showStops = "{{ show_stops }}" !== "False";
    let showNISVehicles = "{{ show_nis }}" !== "False";
    let vehicleMarkerStyle = "{{ vehicle_marker_style or 'default' }}";
    let hoverPosition = null;
    
    let vehicleMarkers = [];
    
    const shapes = {};
    
    const cachedStops = {};
    const stopMarkers = {};
    let currentStopKeys = new Set();
    
    document.body.onload = function() {
        map.updateSize();
    }
    
    updateMap(true);
    if (showRouteLines) {
        updateRouteData();
    }
    
    map.on('moveend', function(event) {
        const zoom = map.getView().getZoom();
        const extent = map.getView().calculateExtent(map.getSize());
        const box = ol.proj.transformExtent(extent, 'EPSG:3857', 'EPSG:4326');
        updateStops(zoom, box);
    });
    
    function updateMap(resetCoordinates) {
        currentShapeIDs = [];
        for (const marker of vehicleMarkers) {
            map.removeOverlay(marker);
        }
        vehicleMarkers = [];
        
        const area = new Area();
        
        if (positions.length === 0) {
            document.getElementById("no-vehicles-message").classList.remove("display-none");
        } else {
            document.getElementById("no-vehicles-message").classList.add("display-none");
        }
        
        for (const position of positions) {
            if (position.shape_id !== null && position.shape_id !== undefined) {
                const shapeID = position.system_id + "_" + position.shape_id;
                if (!(currentShapeIDs.includes(shapeID))) {
                    currentShapeIDs.push(shapeID);
                }
            }
            
            const adherence = position.adherence;
            
            const element = document.createElement("div");
            element.id = "vehicle-marker-" + position.vehicle_id;
            element.className = "marker";
            if (position.offline) {
                element.classList.add("offline");
            }
            if (position.shape_id === null || position.shape_id === undefined) {
                element.classList.add("nis-vehicle");
                if (!showNISVehicles) {
                    element.classList.add("display-none");
                }
            }
            if (position.bearing !== undefined) {
                const sideWidthValue = vehicleMarkerStyle == "mini" ? 8 : 16;
                const bottomWidthValue = vehicleMarkerStyle == "mini" ? 18 : 26;
                const length = Math.floor(position.speed / 10);
                const bearing = document.createElement("div");
                bearing.className = "bearing";
                if (vehicleMarkerStyle === "adherence") {
                    bearing.classList.add('adherence');
                    if (adherence !== undefined && adherence !== null) {
                        bearing.classList.add(adherence.status_class)
                    }
                } else if (vehicleMarkerStyle === "occupancy") {
                    bearing.classList.add("occupancy");
                    bearing.classList.add(position.occupancy_status_class);
                } else if (vehicleMarkerStyle === "livery") {
                    bearing.classList.add("livery-style");
                } else {
                    bearing.style.borderBottomColor = "#" + position.colour;
                }
                bearing.style.marginTop = (-8 - length) + "px";
                bearing.style.borderLeftWidth = sideWidthValue + "px";
                bearing.style.borderRightWidth = sideWidthValue + "px";
                bearing.style.borderBottomWidth = (bottomWidthValue + length) + "px";
                bearing.style.transform = "rotate(" + position.bearing + "deg)";
                element.appendChild(bearing)
            }
            
            let icon;
            if (position.vehicle_id.startsWith("-")) {
                icon = document.createElement("div");
            } else {
                icon = document.createElement("a");
                icon.href = getURL(position.agency_id, position.system_id, "fleet/" + position.vehicle_url_id);
                icon.innerHTML = "<div class='link'></div>"
            }
            icon.className = "icon";
            icon.onmouseenter = function() {
                setHoverPosition(position);
            }
            icon.onmouseleave = function() {
                setHoverPosition(null);
            }
            element.appendChild(icon);
            
            if (vehicleMarkerStyle === "route") {
                icon.classList.add("route-number");
                if (position.source !== "ais") {
                    icon.innerHTML += position.route_number;
                } else {
                    icon.innerHTML += "N/A"
                }
                icon.style.backgroundColor = "#" + position.colour;
            } else if (vehicleMarkerStyle === "vehicle-type") {
                if (position.lat === 0 && position.lon === 0) {
                    icon.innerHTML += getSVG("fish");
                } else if (adherence && adherence.value <= -66) {
                    icon.innerHTML += getSVG("snail");
                } else {
                    icon.innerHTML += getSVG(position.vehicle_icon);
                }
                icon.style.backgroundColor = "#" + position.colour;
            } else if (vehicleMarkerStyle === "mini") {
                element.classList.add("small");
                icon.classList.add("mini");
                icon.style.backgroundColor = "#" + position.colour;
            } else if (vehicleMarkerStyle === "adherence") {
                icon.classList.add("adherence");
                if (adherence === undefined || adherence === null) {
                    if (position.source !== "ais" && position.route_number === "NIS") {
                        icon.innerHTML += "NIS";
                    } else {
                        icon.innerHTML += "N/A"
                    }
                } else {
                    icon.classList.add(adherence.status_class);
                    icon.innerHTML += adherence.value;
                    const adherenceValue = parseInt(adherence.value);
                    if (adherenceValue >= 100 || adherenceValue <= -100) {
                        icon.classList.add("smaller-font");
                    }
                }
            } else if (vehicleMarkerStyle === "occupancy" && position.occupancy_icon) {
                icon.classList.add("occupancy");
                icon.classList.add(position.occupancy_status_class);
                icon.innerHTML += getSVG(position.occupancy_icon);
            } else if (vehicleMarkerStyle === "livery" && position.livery) {
                icon.classList.add("livery");
                icon.innerHTML = '<img src="/img/liveries/' + position.livery  +'.png" />';
            } else if (vehicleMarkerStyle === "speed" && position.speed !== undefined) {
                icon.classList.add("speed");
                icon.innerHTML = position.speed + '<div class="units">km/h</div>';
                icon.style.backgroundColor = "#" + position.colour;
            } else {
                if (position.source !== "ais") {
                    icon.classList.add("vehicle-route");
                }
                const column = document.createElement("div");
                column.className = "column center gap-0";
                if (position.lat === 0 && position.lon === 0) {
                    column.innerHTML = getSVG("fish");
                } else if (adherence && adherence.value <= -66) {
                    column.innerHTML = getSVG("snail");
                } else {
                    column.innerHTML = getSVG(position.vehicle_icon);
                }
                if (position.source !== "ais") {
                    const routeElement = document.createElement("div");
                    routeElement.className = "number";
                    routeElement.innerHTML = position.route_number;
                    column.appendChild(routeElement);
                }
                icon.appendChild(column);
                icon.style.backgroundColor = "#" + position.colour;
            }
            
            const details = document.createElement("div");
            details.className = "details";
            element.appendChild(details);
            
            const title = document.createElement("div");
            title.className = "title";
            title.innerHTML = position.vehicle_name;
            if (position.decoration != null) {
                title.innerHTML += " <span class='decoration'>" + position.decoration + "</span>";
            }
            details.appendChild(title);
            
            const content = document.createElement("div");
            content.className = "content hover-only";
            details.appendChild(content);
            
            const model = document.createElement("div");
            model.className = "lighter-text";
            model.innerHTML = position.vehicle_year_model;
            content.appendChild(model);
            
            if (!position.offline && position.source !== "ais") {
                const headsignElement = document.createElement("div");
                if (position.headsign === "Not In Service") {
                    headsignElement.innerHTML = position.headsign;
                } else {
                    headsignElement.className = "headsign";
                
                    const routeLine = document.createElement("div");
                    routeLine.className = "route-line";
                    routeLine.style.backgroundColor = "#" + position.colour;
                    
                    let headsign = "";
                    if (position.enable_stacked_headsigns && position.headsign.includes("/")) {
                        const headsignParts = position.headsign.split("/", 2);
                        headsign = "<div class='column'>" + headsignParts[0].trim() + "<div class='lighter-text'>" + headsignParts[1].trim() + "</div></div>";
                    } else {
                        headsign = position.headsign;
                    }

                    headsignElement.innerHTML = routeLine.outerHTML + headsign;
                }
                content.appendChild(headsignElement);
            }
            
            if (position.stop_name) {
                const stopElement = document.createElement("div");
                stopElement.className = "row gap-2 lighter-text";
                stopElement.innerHTML = getSVG("stop") + "<span>" + position.stop_name + "</span>";
                content.appendChild(stopElement);
            }
            
            const footer = document.createElement("div");
            footer.className = "lighter-text";
            content.appendChild(footer);
            
            const systemElement = document.createElement("span");
            systemElement.innerHTML = position.system;
            footer.appendChild(systemElement);
            
            if (position.timestamp) {
                if (systemElement) {
                    const separator = document.createElement("span")
                    separator.innerHTML = " • ";
                    footer.appendChild(separator);
                }
                const timestamp = document.createElement("span");
                footer.appendChild(timestamp);
                updateTimestampFunctions.push(function(currentTime) {
                    const difference = getDifference(currentTime, (position.timestamp * 1000) + timestampOffset);
                    timestamp.innerHTML = difference;
                });
            }
            
            if ("{{ show_speed }}" === "True" && position.speed !== undefined) {
                const speedElement = document.createElement("div");
                speedElement.className = "lighter-text";
                speedElement.innerHTML = position.speed + " km/h";
                content.appendChild(speedElement);
            }
            
            const iconsRow = document.createElement("div");
            iconsRow.className = "row center gap-5";
            content.appendChild(iconsRow);
            
            if (adherence !== null && adherence !== undefined) {
                const adherenceElement = document.createElement("div");
                adherenceElement.classList.add("adherence-indicator", adherence.status_class);
                adherenceElement.innerHTML = adherence.value;
                iconsRow.appendChild(adherenceElement);
            }
            
            if (!position.offline && position.show_occupancy && position.occupancy_icon) {
                const occupancyIcon = document.createElement("div");
                occupancyIcon.className = "occupancy-icon";
                occupancyIcon.classList.add(position.occupancy_status_class);
                occupancyIcon.innerHTML = getSVG(position.occupancy_icon);
                iconsRow.appendChild(occupancyIcon);
            }
            
            const agencyLogo = document.createElement("img");
            agencyLogo.className = "agency-logo";
            agencyLogo.src = "/img/agencies/" + position.agency_id + ".png";
            agencyLogo.onerror = function() {
                agencyLogo.style.visibility = 'hidden';
            };
            iconsRow.appendChild(agencyLogo);
            
            if (position.lat != 0 && position.lon != 0) {
                area.combine(position.lat, position.lon);
            }
            
            const marker = new ol.Overlay({
                position: ol.proj.fromLonLat([position.lon, position.lat]),
                positioning: 'center-center',
                element: element,
                stopEvent: false,
            });
            map.addOverlay(marker);
            vehicleMarkers.push(marker);
        }
        
        if (resetCoordinates && area.isValid) {
            area.makePointIfTooSmall();
            if (area.isPoint) {
                map.getView().setCenter(ol.proj.fromLonLat(area.point));
                map.getView().setZoom(15);
            } else {
                const topPadding = window.screen.width > 1000 ? 100 : 200;
                const leftPadding = window.screen.width > 1000 ? 400 : 100;
                map.getView().fit(ol.proj.transformExtent(area.box, ol.proj.get("EPSG:4326"), ol.proj.get("EPSG:3857")), {
                    padding: [topPadding, 100, 100, leftPadding]
                });
            }
        }
        
        for (const shapeID in shapes) {
            if (currentShapeIDs.includes(shapeID)) {
                shapes[shapeID].setVisible(showRouteLines);
            } else {
                shapes[shapeID].setVisible(false);
            }
        }
    }
    
    function toggleAutomaticRefresh() {
        automaticRefresh = !automaticRefresh;
        const checkbox = document.getElementById("auto-refresh-checkbox");
        checkbox.classList.toggle("selected");
        setCookie("auto_refresh", automaticRefresh ? "true" : "false");
        
        if (automaticRefresh) {
            updatePositionData();
        }
    }
    
    function toggleRouteLines() {
        showRouteLines = !showRouteLines;
        const checkbox = document.getElementById("show-route-lines-checkbox");
        checkbox.classList.toggle("selected");
        setCookie("show_route_lines", showRouteLines ? "true" : "false");
        
        for (const shapeID of currentShapeIDs) {
            if (shapeID in shapes) {
                shapes[shapeID].setVisible(showRouteLines);
            }
        }
        if (showRouteLines) {
            updateRouteData();
        }
    }
    
    function toggleStops() {
        showStops = !showStops;
        const checkbox = document.getElementById("show-stops-checkbox");
        checkbox.classList.toggle("selected");
        setCookie("show_stops", showStops ? "true" : "false");
        
        if (showStops) {
            const zoom = map.getView().getZoom();
            const extent = map.getView().calculateExtent(map.getSize());
            const box = ol.proj.transformExtent(extent, 'EPSG:3857', 'EPSG:4326');
            updateStops(zoom, box);
        } else {
            for (key in stopMarkers) {
                removeStopMarkers(key);
            }
        }
    }
    
    function toggleNISVehicles() {
        showNISVehicles = !showNISVehicles;
        const checkbox = document.getElementById("show-nis-checkbox");
        checkbox.classList.toggle("selected");
        setCookie("show_nis", showNISVehicles ? "true" : "false");
        
        for (const element of document.getElementsByClassName("nis-vehicle")) {
            if (showNISVehicles) {
                element.classList.remove("display-none");
            } else {
                element.classList.add("display-none");
            }
        }
    }
    
    function setVehicleMarkerStyle(style) {
        const oldElement = document.getElementById("vehicle-marker-style-" + vehicleMarkerStyle);
        if (oldElement !== null) {
            oldElement.classList.remove("selected");
        }
        vehicleMarkerStyle = style;
        const newElement = document.getElementById("vehicle-marker-style-" + style);
        if (newElement !== null) {
            newElement.classList.add("selected");
        }
        setCookie("vehicle_marker_style", style);
        updateMap(false);
    }
    
    function updatePositionData() {
        const request = new XMLHttpRequest();
        request.open("GET", "{{ context.url('api', 'positions') }}", true);
        request.responseType = "json";
        request.onload = function() {
            if (request.status === 200) {
                const lastUpdated = request.response.last_updated;
                const element = document.getElementById("last-updated");
                if (element !== null && element !== undefined && element.innerHTML.trim() !== "Updated " + lastUpdated) {
                    element.innerHTML = "Updated " + lastUpdated;
                    positions = request.response.positions;
                    updateMap(false);
                    if (showRouteLines) {
                        updateRouteData()
                    }
                }
            }
        };
        request.send();
    }
    
    function updateRouteData() {
        for (const position of positions) {
            if (position.shape_id === null || position.shape_id === undefined) {
                continue;
            }
            const shapeID = position.system_id + "_" + position.shape_id
            if (shapeID in shapes) {
                continue;
            }
            const request = new XMLHttpRequest();
            request.open("GET", getURL(null, position.system_id, "api/shape/" + position.shape_id), true);
            request.responseType = "json";
            request.onload = function() {
                if (request.status === 200) {
                    if (shapeID in shapes) {
                        shapes[shapeID].setVisible(showRouteLines);
                    } else {
                        const layer = new ol.layer.Vector({
                            className: "ol-layer route-layer",
                            source: new ol.source.Vector({
                                features: [
                                    new ol.Feature({
                                        geometry: new ol.geom.LineString(request.response.points.map(function (point) {
                                            return ol.proj.fromLonLat([point.lon, point.lat])
                                        })),
                                        name: shapeID
                                    })
                                ],
                                wrapX: false
                            }),
                            style: new ol.style.Style({
                                stroke: new ol.style.Stroke({
                                    color: "#" + position.colour,
                                    width: request.response.line_width,
                                    lineCap: "butt"
                                })
                            }),
                            visible: showRouteLines,
                            zIndex: 1
                        });
                        shapes[shapeID] = layer;
                        map.addLayer(layer);
                    }
                }
            };
            request.send();
        }
    }
    
    function setHoverPosition(position) {
        if (showRouteLines) {
            return
        }
        if (hoverPosition !== null) {
            const shapeID = hoverPosition.system_id + "_" + hoverPosition.shape_id
            if (shapeID in shapes) {
                shapes[shapeID].setVisible(false);
            }
        }
        if (position !== null) {
            if (position.shape_id === null || position.shape_id === undefined) {
                return;
            }
            const shapeID = position.system_id + "_" + position.shape_id
            if (shapeID in shapes) {
                shapes[shapeID].setVisible(true);
            } else {
                const request = new XMLHttpRequest();
                request.open("GET", getURL(null, position.system_id, "api/shape/" + position.shape_id), true);
                request.responseType = "json";
                request.onload = function() {
                    if (request.status === 200) {
                        if (shapeID in shapes) {
                            shapes[shapeID].setVisible(shapeID, hoverPosition == position);
                        } else {
                            const layer = new ol.layer.Vector({
                                className: "ol-layer route-layer",
                                source: new ol.source.Vector({
                                    features: [
                                        new ol.Feature({
                                            geometry: new ol.geom.LineString(request.response.points.map(function (point) {
                                                return ol.proj.fromLonLat([point.lon, point.lat])
                                            })),
                                            name: shapeID
                                        })
                                    ],
                                    wrapX: false
                                }),
                                style: new ol.style.Style({
                                    stroke: new ol.style.Stroke({
                                        color: "#" + position.colour,
                                        width: request.response.line_width,
                                        lineCap: "butt"
                                    })
                                }),
                                visible: hoverPosition == position,
                                zIndex: 1
                            })
                            shapes[shapeID] = layer;
                            map.addLayer(layer);
                        }
                    }
                };
                request.send();
            }
        }
        hoverPosition = position;
    }
    
    function updateStops(zoom, box) {
        if (!showStops) {
            return
        }
        const minZoom = window.screen.width > 1000 ? 14.5 : 14;
        if (zoom >= minZoom) {
            const minLat = box[1];
            const maxLat = box[3];
            const latPadding = (maxLat - minLat) / 2;
            
            const minLon = box[0];
            const maxLon = box[2];
            const lonPadding = (maxLon - minLon) / 2;
            
            const size = 0.01;
            
            const firstLat = Math.round((minLat - latPadding - size) * 100) / 100;
            const firstLon = Math.round((minLon - lonPadding - size) * 100) / 100;
            const lastLat = Math.round((maxLat + latPadding + size) * 100) / 100;
            const lastLon = Math.round((maxLon + lonPadding + size) * 100) / 100;
            
            let newStopKeys = new Set();
            for (let lat = firstLat; lat <= lastLat; lat += size) {
                for (let lon = firstLon; lon <= lastLon; lon += size) {
                    const roundedLat = Math.round(lat * 100) / 100;
                    const roundedLon = Math.round(lon * 100) / 100;
                    const key = roundedLat + ":" + roundedLon;
                    newStopKeys.add(key);
                    loadStops(key, roundedLat, roundedLon, size);
                }
            }
            for (const key of currentStopKeys.difference(newStopKeys)) {
                removeStopMarkers(key);
            }
            currentStopKeys = newStopKeys;
        } else {
            for (const key in stopMarkers) {
                removeStopMarkers(key);
            }
        }
    }
    
    function removeStopMarkers(key) {
        if (key in stopMarkers) {
            for (const marker of stopMarkers[key]) {
                map.removeOverlay(marker);
            }
            stopMarkers[key] = [];
        }
    }
    
    function loadStops(key, lat, lon, size) {
        if (key in cachedStops) {
            updateStopMarkers(key);
        } else {
            const url = getURL(currentAgencyID, currentSystemID, "api/stops", {
                "lat": lat,
                "lon": lon,
                "size": size
            });
            const request = new XMLHttpRequest();
            request.open("GET", url, true);
            request.responseType = "json";
            request.onload = function() {
                if (request.status === 200) {
                    cachedStops[key] = request.response.stops;
                    updateStopMarkers(key);
                }
            };
            request.send();
        }
    }
    
    function updateStopMarkers(key) {
        if (key in stopMarkers && stopMarkers[key].length > 0) {
            return
        }
        let markers = [];
        for (const stop of cachedStops[key]) {
            const element = document.createElement("div");
            element.className = "marker small";
            
            const icon = document.createElement("a");
            icon.className = "icon";
            icon.href = getURL(null, stop.system_id, "stops/" + stop.url_id);
            icon.innerHTML = "<div class='link'></div>" + getSVG("stop");
            if (stop.routes.length > 0) {
                icon.style.backgroundColor = "#" + stop.routes[0].colour;
            } else {
                icon.style.backgroundColor = "#666666";
            }
            
            const details = document.createElement("div");
            details.className = "details hover-only";
            
            if (stop.number !== null && stop.number !== undefined) {
                const title = document.createElement("div");
                title.className = "title";
                title.innerHTML = stop.number;
                details.appendChild(title);
            }
            
            const content = document.createElement("div");
            content.className = "content";
            content.innerHTML = stop.name
            
            const routeList = document.createElement("div");
            routeList.className = "route-list";
            for (const route of stop.routes) {
                routeList.innerHTML += "<span class='route' style='background-color: #" + route.colour + ";'>" + route.number + "</span>";
            }
            content.appendChild(routeList);
            
            const agencyLogo = document.createElement("img");
            agencyLogo.className = "agency-logo";
            agencyLogo.src = "/img/agencies/" + stop.agency_id + ".png";
            agencyLogo.onerror = function() {
                agencyLogo.style.visibility = 'hidden';
            };
            content.innerHTML += "<div class='row gap-5'>" + agencyLogo.outerHTML + stop.system_name + "</div>";
            
            details.appendChild(content);
            
            element.appendChild(icon);
            element.appendChild(details);
            
            const marker = new ol.Overlay({
                position: ol.proj.fromLonLat([stop.lon, stop.lat]),
                positioning: "center-center",
                element: element,
                stopEvent: false
            })
            map.addOverlay(marker);
            markers.push(marker);
        }
        stopMarkers[key] = markers;
    }
</script>

% if config.realtime_enabled:
    <script>
        setTimeout(function() {
            if (automaticRefresh) {
                updatePositionData();
            }
            setInterval(function() {
                if (automaticRefresh) {
                    updatePositionData();
                }
            }, 1000 * 60);
        }, 1000 * (timeToNextUpdate + 15));
    </script>
% end
