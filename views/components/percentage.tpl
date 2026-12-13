
% inverted = get('inverted', False)
% if denominator == 0:
    <div class="percentage tooltip-anchor">
        {{ numerator }} / {{ denominator }}
        <div class="tooltip right">💥</div>
    </div>
% else:
    % percentage = (numerator / denominator) * 100
    % if percentage < get('low_cutoff', 25):
        % percentage_class = 'low'
    % elif percentage >= get('high_cutoff', 75):
        % percentage_class = 'high'
    % else:
        % percentage_class = 'mid'
    % end   
    % percentage_rounded = round(percentage, get('accuracy', 2))
    % if percentage_rounded % 1 == 0:
        % percentage_rounded = int(percentage_rounded)
    % end
    <div class="percentage {{ percentage_class }} {{ 'inverted' if inverted else '' }} tooltip-anchor">
        % if get('show_percentage', False):
            {{ percentage_rounded }}%
        % else:
            {{ numerator }} / {{ denominator }}
            <div class="tooltip right">
                {{ percentage_rounded }}%
            </div>
        % end
    </div>
% end
