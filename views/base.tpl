
% from models.context import Context

<html>
    <head>
        % if settings.enable_analytics:
            <!-- Google tag (gtag.js) -->
            <script async src="https://www.googletagmanager.com/gtag/js?id={{ settings.analytics_key }}"></script>
            <script>
                window.dataLayer = window.dataLayer || [];
                function gtag(){dataLayer.push(arguments);}
                gtag("js", new Date());
                gtag("config", "{{ settings.analytics_key }}");
            </script>
        % end
        
        <title>
            % if context.agency or context.system:
                {{ context }} | {{ title }}
            % else:
                {{ province.site_name }} | {{ title }}
            % end
        </title>
        
        <link rel="icon" type="image/png" href="/img/logos/{{ province.path_id }}/favicon-16.png" sizes="16x16" />
        <link rel="icon" type="image/png" href="/img/logos/{{ province.path_id }}/favicon-32.png" sizes="32x32" />
        <link rel="icon" type="image/png" href="/img/logos/{{ province.path_id }}/favicon-48.png" sizes="48x48" />
        <link rel="apple-touch-icon" type="image/png" href="/img/logos/{{ province.path_id }}/apple-touch-icon.png" sizes="180x180">
        
        % if context.system:
            <meta name="description" content="{{ context }} Transit Schedules and {{ context.format_model_category() }} Tracking" />
            <meta name="keywords" content="Transit, {{ province }}, {{ context.format_model_category() }} Tracking, {{ context }}, {{ context.agency }}" />
        % else:
            <meta name="description" content="Transit Schedules and Bus Tracking in {{ province.code }}" />
            <meta name="keywords" content="Transit, {{ province }}, Bus Tracking" />
        % end
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta charset="UTF-8" />
        
        <meta name="format-detection" content="telephone=no">
        <meta name="format-detection" content="date=no">
        <meta name="format-detection" content="address=no">
        <meta name="format-detection" content="email=no">
        
        % if get('disable_indexing', False):
            <meta name="robots" content="noindex">
        % end
        
        <link rel="preconnect" href="https://fonts.googleapis.com">
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
        <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:ital,wght@0,100..800;1,100..800&family=Lato:ital,wght@0,100;0,300;0,400;0,700;0,900;1,100;1,300;1,400;1,700;1,900&family=Lora:ital,wght@0,400..700;1,400..700&display=swap" rel="stylesheet">
        
        % if context.system:
            <meta property="og:title" content="{{ context }} | {{ title }}">
        % else:
            <meta property="og:title" content="{{ province.site_name }} | {{ title }}">
        % end
        <meta property="og:description" content="Transit schedules and bus tracking" />
        <meta property="og:type" content="website" />
        <meta property="og:url" content="{{ context.url(*path) }}" />
        <meta property="og:image" content="{{ context.url('img', 'logos', province.path_id, 'meta-logo.png') }}" />
        <meta property="og:image:type" content="image/png" />
        <meta property="og:image:width" content="1200" />
        <meta property="og:image:height" content="630" />
        <meta property="og:image:alt" content="{{ province.site_name }} Logo" />
        <meta property="og:site_name" content="{{ province.site_name }}" />
        
        <link rel="stylesheet" href="/style/main.css?version={{ version }}" />
        
        <link rel="stylesheet" media="screen and (min-width: 1001px)" href="/style/devices/desktop.css?version={{ version }}" />
        <link rel="stylesheet" media="screen and (min-width: 501px) and (max-width: 1000px)" href="/style/devices/tablet.css?version={{ version }}" />
        <link rel="stylesheet" media="screen and (max-width: 500px)" href="/style/devices/mobile.css?version={{ version }}" />
        
        % if theme.light and theme.dark:
            % if theme_variant == 'light':
                <link rel="stylesheet" href="/style/light.css?version={{ version }}" />
                <link rel="stylesheet" href="/style/themes/{{ theme.id }}.light.css?version={{ version }}" />
                % if high_contrast:
                    <link rel="stylesheet" href="/style/contrast/light.css?version={{ version }}" />
                % end
            % elif theme_variant == 'dark':
                <link rel="stylesheet" href="/style/dark.css?version={{ version }}" />
                <link rel="stylesheet" href="/style/themes/{{ theme.id }}.dark.css?version={{ version }}" />
                % if high_contrast:
                    <link rel="stylesheet" href="/style/contrast/dark.css?version={{ version }}" />
                % end
            % else:
                <link rel="stylesheet" media="screen and (prefers-color-scheme: light)" href="/style/light.css?version={{ version }}" />
                <link rel="stylesheet" media="screen and (prefers-color-scheme: dark)" href="/style/dark.css?version={{ version }}" />
                <link rel="stylesheet" media="screen and (prefers-color-scheme: light)" href="/style/themes/{{ theme.id }}.light.css?version={{ version }}" />
                <link rel="stylesheet" media="screen and (prefers-color-scheme: dark)" href="/style/themes/{{ theme.id }}.dark.css?version={{ version }}" />
                % if high_contrast:
                    <link rel="stylesheet" media="screen and (prefers-color-scheme: light)" href="/style/contrast/light.css?version={{ version }}" />
                    <link rel="stylesheet" media="screen and (prefers-color-scheme: dark)" href="/style/contrast/dark.css?version={{ version }}" />
                % end
            % end
        % else:
            % if theme.light:
                <link rel="stylesheet" href="/style/light.css?version={{ version }}" />
            % elif theme.dark:
                <link rel="stylesheet" href="/style/dark.css?version={{ version }}" />
            % end
            <link rel="stylesheet" href="/style/themes/{{ theme.id }}.css?version={{ version }}" />
            % if high_contrast:
                % if theme.light:
                    <link rel="stylesheet" href="/style/contrast/light.css?version={{ version }}" />
                % elif theme.dark:
                    <link rel="stylesheet" href="/style/contrast/dark.css?version={{ version }}" />
                % end
            % end
        % end
        
        % if include_maps:
            <script src="/js/area.js?version={{ version }}"></script>
            <script src="https://cdn.jsdelivr.net/npm/ol@v10.8.0/dist/ol.js"></script>
            <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/ol@v10.8.0/ol.css">
        % end
        
        % if enable_refresh and config.realtime_enabled:
            <script>
                const date = new Date();
                const timeToNextUpdate = 60 - date.getSeconds();
                
                setTimeout(function() {
                    const element = document.getElementById("refresh-button")
                    element.classList.remove("disabled");
                    element.innerHTML += "<div class='tooltip right'>Refresh Page</div>";
                    element.onclick = refresh
                }, 1000 * (timeToNextUpdate + 15));
                
                function refresh() {
                    location.reload();
                }
            </script>
        % end
        
        <script>
            document.addEventListener("DOMContentLoaded", function (event) { 
                const windowScrollPosition = localStorage.getItem("windowScrollPosition");
                const mainScrollPosition = localStorage.getItem("mainScrollPosition");
                if (windowScrollPosition) {
                    localStorage.removeItem("windowScrollPosition");
                    window.scrollTo(0, windowScrollPosition);
                }
                if (mainScrollPosition) {
                    localStorage.removeItem("mainScrollPosition");
                    const main = document.getElementById("main");
                    main.scrollTo(0, mainScrollPosition);
                }
            });
            
            const svgs = {};
            const currentAgencyID = "{{ context.agency_id is None }}" === "True" ? null : "{{ context.agency_id }}";
            const currentSystemID = "{{ context.system_id is None }}" === "True" ? null : "{{ context.system_id }}";   
            const showStopNumbers = "{{ config.show_stop_number }}" == "True";     
            
            function getSVG(name) {
                return svgs[name];
            }
            
            function toggleNavigationMenu() {
                document.getElementById("navigation-menu").classList.toggle("display-none");
                document.getElementById("search").classList.add("display-none");
            }
            
            String.prototype.format = function() {
                a = this;
                for (k in arguments) {
                    a = a.replace("{" + k + "}", arguments[k])
                }
                return a
            }
            
            function getURL(agencyID, systemID, path, params=null) {
                let url;
                const query = [];
                
                if ("{{ settings.root_domain is None }}" === "True") {
                    url = "/" + path;
                } else {
                    url = "{{ settings.root_domain }}".format(path)
                }
                
                if (systemID) {
                    if ("{{ settings.system_domain is None }}" === "True") {
                        query.push("system=" + systemID);
                    } else {
                        url = "{{ settings.system_domain }}".format(systemID, path);
                    }
                } else if (agencyID) {
                    if ("{{ settings.agency_domain is None }}" === "True") {
                        query.push("agency=" + agencyID);
                    } else {
                        url = "{{ settings.agency_domain }}".format(agencyID, path);
                    }
                }
                
                if (params) {
                    for (const key in params) {
                        if (params.hasOwnProperty(key) && params[key] !== undefined && params[key] !== null) {
                            query.push(key + "=" + params[key]);
                        }
                    }
                }
                if (query.length === 0) {
                    return url;
                }
                return url + "?" + query.join("&");
            }
            
            function setCookie(key, value) {
                const max_age = 60*60*24*365*10;
                if ("{{ settings.cookie_domain }}" == "") {
                    document.cookie = key + "=" + value + "; max-age=" + max_age + "; path=/";
                } else {
                    document.cookie = key + "=" + value + "; max-age=" + max_age + "; domain={{ settings.cookie_domain }}; path=/";
                }
            }
            
            function openSurvey() {
                window.open("https://docs.google.com/forms/d/e/1FAIpQLSegYbUi18Qrm40GSAYIel8NEH3r67vBpJXHGbEqEt2xwDOu9A/viewform?usp=sf_link", "_blank").focus();
                hideSurvey();
            }
            
            function hideSurvey() {
                document.getElementById("survey-banner").classList.add("display-none");
                const now = new Date();
                const expireTime = now.getTime() + 1000 * 60 * 60 * 24 * 60;
                now.setTime(expireTime);
                
                document.cookie = "survey_banner=hide;expires=" + now.toUTCString() + ";domain={{ settings.cookie_domain if settings.cookie_domain else '' }};path=/";
            }
            
            function toggleSection(header, reloadMap = false) {
                if (window.screen.width > 1000) {
                    return;
                }
                const section = header.parentElement;
                section.classList.toggle("closed");
                if (reloadMap && "map" in window) {
                    if (section.classList.contains("closed")) {
                        map.setTarget(null);
                    } else {
                        map.setTarget(document.getElementById("map"));
                        map.updateSize();
                    }
                }
            }
            
            function setLiveryTheme(theme) {
                if (theme !== "") {
                    setCookie("theme", theme);
                    storeCurrentScrollPosition();
                    location.reload();
                }
            }
            
            function getTimestampOffset() {
                const currentLocal = new Date().getTime();
                const currentRemote = parseFloat("{{ timestamp.value }}") * 1000;
                return currentLocal - currentRemote;
            }
            
            const timestampOffset = getTimestampOffset();
            const updateTimestampFunctions = [];
            
            function getDifference(t1, t2) {
                let difference = t1 - t2;
                
                const days = Math.floor(difference / 1000 / 60 / 60 / 24);
                difference -= days * 1000* 60 * 60 * 24;
                
                const hours = Math.floor(difference / 1000 / 60 / 60);
                difference -= hours * 1000 * 60 * 60;
                
                const minutes = Math.floor(difference / 1000 / 60);
                difference -= minutes * 1000 * 60;
                
                const seconds = Math.floor(difference / 1000);
                
                let parts = []
                if (days > 0) {
                    parts.push(days + "d");
                }
                if (hours > 0) {
                    parts.push(hours + "h");
                }
                if (minutes > 0) {
                    parts.push(minutes + "m");
                }
                if (seconds > 0) {
                    parts.push(seconds + "s");
                }
                return parts.join(" ") + " ago";
            }
            
            function storeCurrentScrollPosition() {
                if (window.scrollY > 0) {
                    localStorage.setItem("windowScrollPosition", window.scrollY);
                }
                const main = document.getElementById("main");
                if (main.scrollTop > 0) {
                    localStorage.setItem("mainScrollPosition", main.scrollTop);
                }
            }
        </script>
        
        % include('components/svg_script', name='model/type/artic-bus')
        % include('components/svg_script', name='model/type/artic-trolley-bus')
        % include('components/svg_script', name='model/type/coach-bus')
        % include('components/svg_script', name='model/type/conventional-bus')
        % include('components/svg_script', name='model/type/double-decker-bus')
        % include('components/svg_script', name='model/type/midi-bus')
        % include('components/svg_script', name='model/type/shuttle-bus')
        % include('components/svg_script', name='model/type/trolley-bus')
        % include('components/svg_script', name='model/type/light-rail-train')
        % include('components/svg_script', name='model/type/metro-train')
        % include('components/svg_script', name='model/type/heavy-rail-train')
        % include('components/svg_script', name='model/type/roro-ferry')
        % include('components/svg_script', name='model/type/passenger-ferry')
        % include('components/svg_script', name='model/type/ghost')
        % include('components/svg_script', name='stop')
        % include('components/svg_script', name='route')
        % include('components/svg_script', name='block')
    </head>
    
    <body class="{{ 'full-map' if full_map else '' }}">
        <div id="navigation-bar">
            <a id="title" href="{{ context.url() }}">
                % include('components/svg', name=f'logos/{province.path_id}/logo')
                <div>{{ province.site_name }}</div>
            </a>
            
            % if config.realtime_enabled:
                <a class="navigation-button non-mobile" href="{{ context.url('map') }}">Map</a>
                <a class="navigation-button non-mobile" href="{{ context.url('realtime') }}">Realtime</a>
                <a class="navigation-button desktop-only" href="{{ context.url('history') }}">History</a>
            % else:
                <a class="navigation-button non-mobile" href="{{ context.url('routes/map') }}">Map</a>
                <div class="navigation-button non-mobile disabled">Realtime</div>
                <div class="navigation-button desktop-only disabled">History</div>
            % end
            
            <a class="navigation-button desktop-only" href="{{ context.url('routes') }}">Routes</a>
            <a class="navigation-button desktop-only" href="{{ context.url('stops') }}">Stops</a>
            % if config.enable_blocks:
                <a class="navigation-button desktop-only" href="{{ context.url('blocks') }}">Blocks</a>
            % else:
                <div class="navigation-button desktop-only disabled">Blocks</div>
            % end
            
            <a class="navigation-button desktop-only" href="{{ context.url('about') }}">About</a>
            
            <div class="flex-1"></div>
            
            % if is_admin:
                <a class="navigation-button compact desktop-only tooltip-anchor" href="{{ context.url('admin') }}">
                    % include('components/svg', name='admin')
                    <div class="tooltip left">
                        <div class="title">Administration</div>
                    </div>
                </a>
            % end
            
            % if show_random:
                <a class="navigation-button compact desktop-only tooltip-anchor" href="{{ context.url('random') }}">
                    % include('components/svg', name='random')
                    <div class="tooltip left">
                        <div class="title">Random Page</div>
                    </div>
                </a>
            % end
            
            <a class="navigation-button compact desktop-only tooltip-anchor" href="{{ context.url('favourites') }}">
                % include('components/svg', name='action/favourite')
                <div class="tooltip left">
                    <div class="title">Favourites</div>
                </div>
            </a>
            
            <a class="navigation-button compact desktop-only tooltip-anchor" href="{{ context.url('nearby') }}">
                % include('components/svg', name='nearby')
                <div class="tooltip left">
                    <div class="title">Nearby Stops</div>
                </div>
            </a>
            
            <a class="navigation-button compact desktop-only tooltip-anchor" href="{{ context.url('personalize') }}">
                % include('components/svg', name='personalize')
                <div class="tooltip left">
                    <div class="title">Personalize</div>
                </div>
            </a>
            
            <div class="navigation-button compact" onclick="toggleSearch()">
                <div>
                    % include('components/svg', name='action/search')
                </div>
                <div class="label">Search</div>
            </div>
            
            <div id="navigation-menu-toggle" onclick="toggleNavigationMenu()">
                <div class="line"></div>
                <div class="line"></div>
                <div class="line"></div>
            </div>
        </div>
        <div id="navigation-menu" class="non-desktop display-none">
            % if config.realtime_enabled:
                <a class="menu-button mobile-only" href="{{ context.url('map') }}">
                    % include('components/svg', name='map')
                    <span>Map</span>
                </a>
                <a class="menu-button mobile-only" href="{{ context.url('realtime') }}">
                    % include('components/svg', name='realtime')
                    <span>Realtime</span>
                </a>
                <a class="menu-button" href="{{ context.url('history') }}">
                    % include('components/svg', name='history')
                    <span>History</span>
                </a>
            % else:
                <a class="menu-button mobile-only" href="{{ context.url('routes/map') }}">
                    % include('components/svg', name='map')
                    <span>Map</span>
                </a>
                <div class="menu-button mobile-only disabled">
                    % include('components/svg', name='realtime')
                    <span>Realtime</span>
                </div>
                <div class="menu-button disabled">
                    % include('components/svg', name='history')
                    <span>History</span>
                </div>
            % end
            <a class="menu-button" href="{{ context.url('routes') }}">
                % include('components/svg', name='route')
                <span>Routes</span>
            </a>
            <a class="menu-button" href="{{ context.url('stops') }}">
                % include('components/svg', name='stop')
                <span>Stops</span>
            </a>
            % if config.enable_blocks:
                <a class="menu-button" href="{{ context.url('blocks') }}">
                    % include('components/svg', name='block')
                    <span>Blocks</span>
                </a>
            % else:
                <div class="menu-button disabled">
                    % include('components/svg', name='block')
                    <span>Blocks</span>
                </div>
            % end
            <a class="menu-button" href="{{ context.url('about') }}">
                % include('components/svg', name='about')
                <span>About</span>
            </a>
            <a class="menu-button" href="{{ context.url('favourites') }}">
                % include('components/svg', name='action/favourite')
                <span>Favourites</span>
            </a>
            <a class="menu-button" href="{{ context.url('nearby') }}">
                % include('components/svg', name='nearby')
                <span>Nearby</span>
            </a>
            <a class="menu-button" href="{{ context.url('personalize') }}">
                % include('components/svg', name='personalize')
                <span>Personalize</span>
            </a>
            % if show_random:
                <a class="menu-button" href="{{ context.url('random') }}">
                    % include('components/svg', name='random')
                    <span>Random</span>
                </a>
            % end
            % if is_admin:
                <a class="menu-button" href="{{ context.url('admin') }}">
                    % include('components/svg', name='admin')
                    <span>Admin</span>
                </a>
            % end
        </div>
        <div id="status-bar">
            <div id="system-menu-toggle" onclick="toggleSystemMenuMobile()">
                % include('components/svg', name='system')
            </div>
            <div class="details">
                <div id="system" class="tooltip-anchor {{ 'enable-dropdown' if hide_systems else '' }}" onclick="toggleSystemMenuDesktop()">
                    % if context.system:
                        {{ context }}
                        % if context.system_id in favourite_system_ids:
                            % include('components/svg', name='action/favourite')
                        % end
                    % elif context.agency:
                        {{ context }}
                    % else:
                        All Transit Systems
                    % end
                    % if show_help_text:
                        <div class="tooltip right">Toggle Systems List</div>
                    % end
                    % if favourite_system_ids:
                        <div id="favourite-systems-dropdown">
                            % if context.system is None and context.agency is None:
                                <span class="system-button current all-systems" onclick="event.stopPropagation()">All Transit Systems</span>
                            % else:
                                <a href="{{ Context().url(*path, **path_args) }}" class="system-button all-systems" onclick="event.stopPropagation()">All Transit Systems</a>
                            % end
                            % favourite_systems = sorted([s for s in systems if s.id in favourite_system_ids], key=lambda s: s.name)
                            % for system in favourite_systems:
                                % if system == context.system:
                                    <div class="system-button current" onclick="event.stopPropagation()">
                                        % include('components/agency_logo', agency=system.agency)
                                        <div class="flex-1">{{ system }}</div>
                                        % include('components/svg', name='action/favourite')
                                    </div>
                                % else:
                                    <a href="{{ system.context.url(*path, **path_args) }}" class="system-button" onclick="event.stopPropagation()">
                                        % include('components/agency_logo', agency=system.agency)
                                        <div class="flex-1">{{ system }}</div>
                                        % include('components/svg', name='action/favourite')
                                    </a>
                                % end
                            % end
                        </div>
                    % end
                </div>
                % if last_updated:
                    <div id="last-updated">Updated {{ last_updated.format_web(time_format) }}</div>
                % end
            </div>
            % if config.realtime_enabled:
                <div id="refresh-button" class="disabled tooltip-anchor">
                    % include('components/svg', name='action/refresh')
                </div>
            % else:
                <div id="refresh-button-placeholder">
                    <!-- Used to keep mobile details centred properly -->
                </div>
            % end
        </div>
        <div id="content">
            <div id="system-menu" class="collapse-non-desktop {{ 'collapse-desktop' if hide_systems else '' }}">
                % if context.system is None and context.agency is None:
                    <span class="system-button current all-systems">All Transit Systems</span>
                % else:
                    <a href="{{ Context().url(*path, **path_args) }}" class="system-button all-systems">All Transit Systems</a>
                % end
                % for agency in agencies:
                    % if agency.default_system is None:
                        % if context.system is None and context.agency == agency:
                            <span class="system-button current">
                                % include('components/agency_logo')
                                <div class="flex-1">{{ agency }}</div>
                            </span>
                        % else:
                            <a href="{{ agency.context.url(*path, **path_args) }}" class="system-button">
                                % include('components/agency_logo')
                                <div class="flex-1">{{ agency }}</div>
                            </a>
                        % end
                    % end
                % end
                % if favourite_system_ids:
                    <div class="header">Favourites</div>
                    % favourite_systems = sorted([s for s in systems if s.id in favourite_system_ids], key=lambda s: s.name)
                    % for system in favourite_systems:
                        % if system == context.system:
                            <div class="system-button current">
                                % include('components/agency_logo', agency=system.agency)
                                <div class="flex-1">{{ system }}</div>
                                % include('components/svg', name='action/favourite')
                            </div>
                        % else:
                            <a href="{{ system.context.url(*path, **path_args) }}" class="system-button">
                                % include('components/agency_logo', agency=system.agency)
                                <div class="flex-1">{{ system }}</div>
                                % include('components/svg', name='action/favourite')
                            </a>
                        % end
                    % end
                % end
                % for region in regions:
                    % region_systems = [s for s in systems if s.region == region]
                    % if region_systems:
                        <div class="header">{{ region }}</div>
                        % for system in sorted(region_systems):
                            % if system == context.system:
                                <div class="system-button current">
                                    % include('components/agency_logo', agency=system.agency)
                                    <div class="flex-1">{{ system }}</div>
                                    % if system.id in favourite_system_ids:
                                        % include('components/svg', name='action/favourite')
                                    % end
                                </div>
                            % else:
                                <a href="{{ system.context.url(*path, **path_args) }}" class="system-button">
                                    % include('components/agency_logo', agency=system.agency)
                                    <div class="flex-1">{{ system }}</div>
                                    % if system.id in favourite_system_ids:
                                        % include('components/svg', name='action/favourite')
                                    % end
                                </a>
                            % end
                        % end
                    % end
                % end
            </div>
            <div id="main">
                <div id="banners">
                    % if show_error_banner:
                        <div class="banner">
                            <h1>Realtime Data Feed Issues</h1>
                            <div class="content">Bus tracking is currently unavailable due to issues with the data provider.</div>
                        </div>
                    % end
                    <!-- No banners at the moment -->
                </div>
                % if full_map:
                    <div id="map" class="full-screen"></div>
                    <script>
                        const map = new ol.Map({
                            target: 'map',
                            controls: ol.control.defaults.defaults({
                                zoom: false,
                                rotate: false
                            }),
                            layers: [
                                new ol.layer.Tile({
                                    source: new ol.source.OSM(),
                                    className: "ol-layer tile-layer"
                                })
                            ],
                            view: new ol.View({
                                center: [0, 0],
                                zoom: 3,
                                maxZoom: 22,
                                minZoom: 3
                            }),
                            interactions: ol.interaction.defaults.defaults().extend([
                                new ol.interaction.DblClickDragZoom()
                            ])
                        });
                        map.getViewport().style.cursor = "grab";
                        map.on('pointerdrag', function(event) {
                            map.getViewport().style.cursor = "grabbing";
                        });
                        map.on('pointerup', function(event) {
                            map.getViewport().style.cursor = "grab";
                        });
                    </script>
                    
                    % include('components/loading')
                    % include('components/map_controls')
                % end
                <div id="page">{{ !base }}</div>
            </div>
            <div id="search" class="display-none" tabindex="0">
                <div id="search-header">
                    <div id="search-bar">
                        <input type="text" id="search-input" placeholder="Search" oninput="searchInputChanged()">
                    </div>
                    <div id="search-filters">
                        <div class="flex-1">Filters:</div>
                        % if config.realtime_enabled:
                            <div id="search-filter-vehicle" class="button tooltip-anchor" onclick="toggleSearchVehicleFilter()">
                                % include('components/svg', name=config.default_model_category.icon)
                                <div class="tooltip left">Include {{ context.format_model_category(2) }}</div>
                            </div>
                        % end
                        <div id="search-filter-route" class="button tooltip-anchor" onclick="toggleSearchRouteFilter()">
                            % include('components/svg', name='route')
                            <div class="tooltip left">Include Routes</div>
                        </div>
                        <div id="search-filter-stop" class="button tooltip-anchor" onclick="toggleSearchStopFilter()">
                            % include('components/svg', name='stop')
                            <div class="tooltip left">Include Stops</div>
                        </div>
                        % if config.enable_blocks:
                            <div id="search-filter-block" class="button tooltip-anchor" onclick="toggleSearchBlockFilter()">
                                % include('components/svg', name='block')
                                <div class="tooltip left">Include Blocks</div>
                            </div>
                        % end
                    </div>
                </div>
                <div id="search-placeholder">{{ context.search_placeholder_text() }}</div>
                <div id="search-results" class="display-none">
                    
                </div>
                <div id="search-paging" class="display-none">
                    <div id="search-paging-previous" class="icon button" onclick="searchPreviousPage()">
                        % include('components/svg', name='paging/left')
                    </div>
                    <div id="search-count" class="flex-1">
                        
                    </div>
                    <div id="search-paging-next" class="icon button" onclick="searchNextPage()">
                        % include('components/svg', name='paging/right')
                    </div>
                </div>
            </div>
        </div>
    </body>
</html>

<script>
    const resultsPerPage = 10;
    
    let showSearch = false;
    
    let selectedResultIndex = 0;
    let searchResults = [];
    let searchPage = 0;
    let loadingResults = false;
    let enterPending = false;
    let lastSearchTimestamp = Date.now();
    let cachedResponses = {};
    
    let searchIncludeVehicles = true;
    let searchIncludeRoutes = true;
    let searchIncludeStops = true;
    let searchIncludeBlocks = true;
    
    function toggleSearch() {
        document.getElementById("content").classList.toggle("search-visible");
        
        const searchElement = document.getElementById("search");
        const inputElement = document.getElementById("search-input");
        const menuElement = document.getElementById("navigation-menu");
        
        showSearch = !showSearch;
        if (showSearch) {
            searchElement.classList.remove("display-none");
            menuElement.classList.add("display-none");
            inputElement.focus();
        } else {
            searchElement.classList.add("display-none");
        }
        if ("map" in window) {
            map.updateSize();
        }
    }
    
    function search() {
        const inputElement = document.getElementById("search-input");
        const placeholderElement = document.getElementById("search-placeholder");
        const query = inputElement.value;
        
        const timestamp = Date.now();
        lastSearchTimestamp = timestamp;
        
        if (query === undefined || query === null || query === "") {
            updateSearchView([], 0, "{{ context.search_placeholder_text() }}");
        } else {
            const cacheKey = query + "_" + searchPage;
            if (cacheKey in cachedResponses) {
                const response = cachedResponses[cacheKey];
                const results = response.results;
                const total = response.total;
                
                updateSearchView(results, total, total === 0 ? "No Results" : "Results");
                return;
            }
            
            loadingResults = true;
            if (searchResults.length === 0) {
                placeholderElement.innerHTML = "Loading...";
            }
            const request = new XMLHttpRequest();
            request.open("POST", "{{ context.url('api', 'search') }}", true);
            request.responseType = "json";
            request.onload = function() {
                cachedResponses[cacheKey] = request.response;
                if (timestamp !== lastSearchTimestamp) {
                    // Discard outdated results
                    return;
                }
                const results = request.response.results;
                const total = request.response.total;
                
                updateSearchView(results, total, total === 0 ? "No Results" : "Results");
                
                if (enterPending) {
                    enterPending = false;
                    handleResultsEnter();
                }
            };
            request.onerror = function() {
                if (timestamp !== lastSearchTimestamp) {
                    // Discard outdated results
                    return;
                }
                updateSearchView([], 0, "Error loading search results");
            };
            const data = new FormData();
            data.set("query", query);
            data.set("page", searchPage);
            data.set("count", resultsPerPage);
            data.set("include_vehicles", searchIncludeVehicles ? 1 : 0);
            data.set("include_routes", searchIncludeRoutes ? 1 : 0);
            data.set("include_stops", searchIncludeStops ? 1 : 0);
            data.set("include_blocks", searchIncludeBlocks ? 1 : 0);
            request.send(data);
        }
    }
    
    function buildSearchResultElement(index, result) {
        const element = document.createElement("a");
        element.id = "search-result-entry-" + index;
        element.classList.add("result");
        element.href = result.url;
        
        const icon = document.createElement("div");
        icon.classList.add("icon");
        
        const details = document.createElement("div");
        details.classList.add("details");
        
        switch (result.type) {
            case "block":
                icon.innerHTML = getSVG("block");
                
                const blockID = document.createElement("div");
                blockID.classList.add("name");
                blockID.innerHTML = "Block " + result.data.id;
                details.appendChild(blockID);
                
                const blockRouteList = document.createElement("div");
                blockRouteList.classList.add("route-list");
                for (const route of result.data.routes) {
                    const routeElement = document.createElement("div");
                    routeElement.classList.add("route");
                    routeElement.innerHTML = route.number;
                    routeElement.style.backgroundColor = "#" + route.colour;
                    blockRouteList.appendChild(routeElement);
                }
                details.appendChild(blockRouteList);
                break;
            case "route":
                const routeNumber = document.createElement("div");
                routeNumber.classList.add("route");
                routeNumber.innerHTML = result.data.number;
                routeNumber.style.backgroundColor = result.data.colour;
                icon.appendChild(routeNumber);
                
                const routeName = document.createElement("div");
                routeName.classList.add("name");
                routeName.innerHTML = result.data.name;
                details.appendChild(routeName);
                
                const routeType = document.createElement("div");
                routeType.classList.add("description");
                routeType.innerHTML = result.data.type + " route";
                details.appendChild(routeType);
                break;
            case "stop":
                icon.innerHTML = getSVG("stop");
                
                const stopElement = document.createElement("div");
                stopElement.classList.add("stop");
                
                const stopName = document.createElement("div");
                stopName.classList.add("name", "stop-name");
                stopName.innerHTML = result.data.name;
                stopElement.appendChild(stopName);
                
                if (result.data.show_stop_number) {
                    const stopNumber = document.createElement("div");
                    stopNumber.classList.add("stop-number");
                    stopNumber.innerHTML = result.data.number;
                    stopElement.appendChild(stopNumber);
                }
                
                details.appendChild(stopElement);
                
                const stopRouteList = document.createElement("div");
                stopRouteList.classList.add("route-list");
                for (const route of result.data.routes) {
                    const routeElement = document.createElement("div");
                    routeElement.classList.add("route");
                    routeElement.innerHTML = route.number;
                    routeElement.style.backgroundColor = "#" + route.colour;
                    stopRouteList.appendChild(routeElement);
                }
                details.appendChild(stopRouteList);
                break;
            case "vehicle":
                icon.innerHTML = getSVG(result.data.icon);
                
                const vehicleElement = document.createElement("div");
                vehicleElement.classList.add("vehicle");
                
                const vehicleName = document.createElement("div");
                vehicleName.classList.add("name");
                if (result.data.prefix_title) {
                    vehicleName.innerHTML = result.data.model_category + " " + result.data.name;
                } else {
                    vehicleName.innerHTML = result.data.name;
                }
                vehicleElement.appendChild(vehicleName);
                
                if (result.data.decoration) {
                    const vehicleDecoration = document.createElement("decoration");
                    vehicleDecoration.classList.add("decoration");
                    vehicleDecoration.innerHTML = result.data.decoration;
                    vehicleElement.appendChild(vehicleDecoration);
                }
                
                details.appendChild(vehicleElement);
                
                const yearModel = document.createElement("div");
                yearModel.classList.add("description");
                if (result.data.year_model) {
                    yearModel.innerHTML = result.data.year_model;
                } else {
                    yearModel.innerHTML = "Unknown Year/Model";
                }
                details.appendChild(yearModel);
                break;
            default:
                break;
        }
        
        if (currentSystemID === null) {
            const systemRow = document.createElement("div");
            systemRow.classList.add("row", "gap-5");
            
            const agencyIcon = document.createElement("img");
            agencyIcon.classList.add("agency-logo");
            agencyIcon.src = "/img/agencies/" + result.agency_id + ".png";
            agencyIcon.onerror = function() {
                agencyIcon.style.visibility = "hidden";
            }
            systemRow.appendChild(agencyIcon);
            
            const systemName = document.createElement("div");
            systemName.classList.add("description");
            systemName.innerHTML = result.system_name;
            systemRow.appendChild(systemName);
            
            details.appendChild(systemRow);
        }
        
        element.appendChild(icon);
        element.appendChild(details);
        
        return element;
    }
    
    function updateSearchView(results, total, message) {
        const inputElement = document.getElementById("search-input");
        const placeholderElement = document.getElementById("search-placeholder");
        const pagingElement = document.getElementById("search-paging");
        const countElement = document.getElementById("search-count");
        const resultsElement = document.getElementById("search-results");
        
        loadingResults = false;
        selectedResultIndex = 0;
        
        if (total === 0) {
            placeholderElement.classList.remove("display-none");
            placeholderElement.innerHTML = message;
            if (inputElement.value !== "" && inputElement.value.length < 5 && searchIncludeBlocks) {
                placeholderElement.innerHTML += "<div class='smaller-font'>Note: blocks are only shown after typing 5 or more characters</div>";
            }
            pagingElement.classList.add("display-none");
            countElement.innerHTML = "";
            resultsElement.classList.add("display-none");
            resultsElement.innerHTML = "";
            
            searchResults = [];
        } else {
            placeholderElement.classList.add("display-none");
            placeholderElement.innerHTML = "";
            pagingElement.classList.remove("display-none");
            const min = (searchPage * resultsPerPage) + 1;
            const max = Math.min(total, min + resultsPerPage - 1);
            if (total === 1) {
                countElement.innerHTML = "Showing 1 of 1 result";
            } else {
                countElement.innerHTML = "Showing " + min + " to " + max + " of " + total + " results";
            }
            resultsElement.classList.remove("display-none");
            resultsElement.innerHTML = "";
            for (i = 0; i < results.length; i++) {
                resultsElement.appendChild(buildSearchResultElement(i, results[i]))
            }
            
            searchResults = results.map(function(result, index) {
                return {
                    url: result.url,
                    element: document.getElementById("search-result-entry-" + index)
                }
            });
            setSelectedEntry(0);
        }
        
        updatePagingButtons(total);
        updateKeyboardPressHandlers(total);
    }
    
    function updatePagingButtons(total) {
        const previousButton = document.getElementById("search-paging-previous");
        const nextButton = document.getElementById("search-paging-next");
        if (searchPage === 0) {
            previousButton.classList.add("disabled");
            previousButton.onclick = function() {};
        } else {
            previousButton.classList.remove("disabled");
            previousButton.onclick = searchPreviousPage;
        }
        if ((searchPage * resultsPerPage) >= (total - resultsPerPage)) {
            nextButton.classList.add("disabled");
            nextButton.onclick = function() {};
        } else {
            nextButton.classList.remove("disabled");
            nextButton.onclick = searchNextPage;
        }
    }
    
    function updateKeyboardPressHandlers(total) {
        const searchElement = document.getElementById("search");
        if (total == 0) {
            searchElement.onkeyup = function() {};
            searchElement.onkeydown = function() {};
        } else {
            searchElement.onkeyup = function(event) {
                if (event.keyCode === 13) { // ENTER
                    event.preventDefault();
                    searchResultsEnter();
                }
                if (event.keyCode === 37) { // ARROW KEY LEFT
                    event.preventDefault();
                    searchPreviousPage();
                }
                if (event.keyCode === 38) { // ARROW KEY UP
                    event.preventDefault();
                    searchResultsUp();
                }
                if (event.keyCode === 39) { // ARROW KEY RIGHT
                    event.preventDefault();
                    if ((searchPage + 1) * resultsPerPage < total) {
                        searchNextPage();
                    }
                }
                if (event.keyCode === 40) { // ARROW KEY DOWN
                    event.preventDefault();
                    searchResultsDown();
                }
            };
            searchElement.onkeydown = function(event) {
                // Prevent up/down presses from moving cursor
                if ([37, 38, 39, 40].includes(event.keyCode)) {
                    event.preventDefault();
                    event.stopPropagation();
                }
            };
        }
    }
    
    function searchResultsEnter() {
        if (loadingResults) {
            enterPending = true;
        } else if (selectedResultIndex !== null) {
            window.location = searchResults[selectedResultIndex].url;
        }
    }
    
    function searchResultsDown() {
        if (searchResults.length < 2) {
            return; // Nothing to change for 0 or 1 results
        }
        if (selectedResultIndex === searchResults.length - 1) {
            return; // Can't go down from the last result
        }
        setSelectedEntry(selectedResultIndex + 1);
    }
    
    function searchResultsUp() {
        if (searchResults.length < 2) {
            return; // Nothing to change for 0 or 1 results
        }
        if (selectedResultIndex === 0) {
            return; // Can't go up from the first result
        }
        setSelectedEntry(selectedResultIndex - 1);
    }
    
    function setSelectedEntry(index) {
        if (selectedResultIndex < searchResults.length) {
            searchResults[selectedResultIndex].element.classList.remove("keyboard-selected");
        }
        if (index < searchResults.length) {
            searchResults[index].element.classList.add("keyboard-selected");
        }
        selectedResultIndex = index;
    }
    
    function toggleSearchVehicleFilter() {
        searchIncludeVehicles = !searchIncludeVehicles;
        toggleFilter(searchIncludeVehicles, "search-filter-vehicle");
    }
    
    function toggleSearchRouteFilter() {
        searchIncludeRoutes = !searchIncludeRoutes;
        toggleFilter(searchIncludeRoutes, "search-filter-route");
    }
    
    function toggleSearchStopFilter() {
        searchIncludeStops = !searchIncludeStops;
        toggleFilter(searchIncludeStops, "search-filter-stop");
    }
    
    function toggleSearchBlockFilter() {
        searchIncludeBlocks = !searchIncludeBlocks;
        toggleFilter(searchIncludeBlocks, "search-filter-block");
    }
    
    function toggleFilter(selected, id) {
        const element = document.getElementById(id);
        if (selected) {
            element.classList.remove("inactive");
        } else {
            element.classList.add("inactive");
        }
        cachedResponses = {};
        searchPage = 0;
        search();
    }
    
    function searchInputChanged() {
        searchPage = 0;
        search();
    }
    
    function searchNextPage() {
        searchPage += 1;
        search();
    }
    
    function searchPreviousPage() {
        if (searchPage === 0) {
            return;
        }
        searchPage -= 1;
        search();
    }
    
    function toggleSystemMenuMobile() {
        document.getElementById("system-menu").classList.toggle("collapse-non-desktop");
    }
    
    function toggleSystemMenuDesktop() {
        document.getElementById("system").classList.toggle("enable-dropdown");
        const element = document.getElementById("system-menu");
        element.classList.toggle("collapse-desktop");
        if (element.classList.contains("collapse-desktop")) {
            setCookie("hide_systems", "yes");
        } else {
            setCookie("hide_systems", "no");
        }
        if ("map" in window) {
            map.updateSize();
        }
    }
    
    function updateAllTimestamps() {
        const currentTime = new Date().getTime();
        for (const func of updateTimestampFunctions) {
            func(currentTime);
        }
    }
    
    if (updateTimestampFunctions.length > 0) {
        updateAllTimestamps();
        setInterval(updateAllTimestamps, 1000)
    }
</script>
