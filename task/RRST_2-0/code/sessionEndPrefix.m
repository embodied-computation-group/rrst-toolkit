function prefix = sessionEndPrefix(status)
%SESSIONENDPREFIX File name prefix of a saved run, by its end status.
%   "complete" -> '' (the only files that block a session from being run again, see
%   checkSessionIsNew), "aborted" -> 'Aborted_', "error" -> 'Error_', "tutorial" -> 'Tutorial_'
%   (a tutorial-only run: no task data, never blocks a session).
switch string(status)
    case "complete", prefix = '';
    case "aborted",  prefix = 'Aborted_';
    case "tutorial", prefix = 'Tutorial_';
    otherwise,       prefix = 'Error_';
end
end