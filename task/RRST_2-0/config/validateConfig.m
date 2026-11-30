function validateConfig(cfg)
%VALIDATECONFIG Reject a task configuration that cannot run as intended.
%   validateConfig(cfg)   errors with rrst:badConfig and the reason.
%   Device-dependent limits (mm levels vs the device's range) are checked again by
%   rrst.Stimulator.validateLevels once the device record is known.

bad = @(msg, varargin) error('rrst:badConfig', ['Configuration: ' msg], varargin{:});

m = cfg.device.motion;
if ~all(isfield(m, {'speed', 'acceleration', 'chopperMode'}))
    bad('device.motion needs speed, acceleration and chopperMode.');
end
if ~any(string(m.chopperMode) == ["SpreadCycle" "StealthChop"])
    bad('device.motion.chopperMode must be "SpreadCycle" or "StealthChop" (got "%s").', ...
        string(m.chopperMode));
end
for name = ["speed" "acceleration"]
    v = m.(name);
    if ~(isnumeric(v) && isscalar(v) && v == round(v) && v > 0)
        bad('device.motion.%s must be a positive integer.', name);
    end
end
if string(m.chopperMode) == "StealthChop" && m.speed > 16000
    % Martin's reliability tests, 2026-10-28: StealthChop lost steps at peak speeds of
    % 20000 steps/s (once in two runs) and 25000 and above (every run).
    bad('StealthChop loses steps above about 16000 steps/s (got %d). Use SpreadCycle or slow down.', ...
        m.speed);
end
if ~any(cfg.stim.unit == ["percent" "mm"])
    bad('stim.unit must be "percent" or "mm" (got "%s").', cfg.stim.unit);
end
switch cfg.procedure
    case "psi"
        nTotal = cfg.psi.numTrials + cfg.metacogTrials;
        levels = cfg.psi.stimRange;
    case "quest"
        nTotal = cfg.quest.numStaircases * cfg.quest.numTrials + cfg.metacogTrials;
        levels = [cfg.quest.xMin cfg.quest.xMax];
    otherwise
        bad('procedure "%s" is not ported to 2.0 (use "psi" or "quest").', cfg.procedure);
end
if mod(nTotal, 2) ~= 0
    bad(['the total number of trials (%d) must be even, so the stimulus is in the ' ...
         'first and second breath equally often.'], nTotal);
end
if any(levels < 0)
    bad('stimulus levels must be >= 0.');
end
if cfg.stim.unit == "percent" && any([levels cfg.stim.restRange] > 100)
    bad('percent levels must be <= 100 (got max %g).', max([levels cfg.stim.restRange]));
end
if cfg.runTutorial && cfg.stim.unit == "percent" && ...
        any([cfg.tutorial.easyStim cfg.tutorial.hardStim cfg.tutorial.exampleStimuli] > 100)
    bad('tutorial levels must be <= 100 percent.');
end
if numel(cfg.tutorial.stimInAlt) ~= numel(cfg.tutorial.exampleStimuli)
    bad('tutorial.stimInAlt needs one breath (1 or 2) per tutorial.exampleStimuli level.');
end
if ~all(ismember(cfg.tutorial.stimInAlt, [1 2]))
    bad('tutorial.stimInAlt must contain only 1 (first breath) or 2 (second breath).');
end
if ~isfield(cfg, 'tutorialMode') || ~any(string(cfg.tutorialMode) == ["full" "reminder"])
    bad('tutorialMode must be "full" or "reminder".');
end
if ~isfield(cfg, 'tutorialOnly') || ~islogical(cfg.tutorialOnly) || ~isscalar(cfg.tutorialOnly)
    bad('tutorialOnly must be true or false.');
end
if cfg.tutorialOnly && ~cfg.runTutorial
    bad('tutorialOnly needs runTutorial = true.');
end
if cfg.tutorialOnly && string(cfg.tutorialMode) ~= "full"
    bad('tutorialOnly runs the full tutorial (tutorialMode "full").');
end
if numel(cfg.tutorial.reminderStimInAlt) ~= numel(cfg.tutorial.reminderStimuli) || ...
        ~all(ismember(cfg.tutorial.reminderStimInAlt, [1 2]))
    bad('tutorial.reminderStimInAlt needs one breath (1 or 2) per tutorial.reminderStimuli level.');
end
if cfg.runTutorial && cfg.stim.unit == "percent" && any(cfg.tutorial.reminderStimuli > 100)
    bad('tutorial.reminderStimuli must be <= 100 percent.');
end
if cfg.timing.itiMin > cfg.timing.itiMax
    bad('timing.itiMin must not exceed timing.itiMax.');
end
if isfield(cfg.noise, 'file') && strlength(string(cfg.noise.file)) > 0 && ~isfile(cfg.noise.file)
    bad('noise.file not found: %s', cfg.noise.file);
end
if isfield(cfg, 'subject')
    s = cfg.subject;
    if isfield(s, 'id') && ~isempty(s.id) && ...
            ~(isnumeric(s.id) && isscalar(s.id) && s.id == round(s.id) && s.id >= 1 && s.id <= 9999)
        bad('subject.id must be a whole number from 1 to 9999, or empty to ask.');
    end
    if isfield(s, 'session') && ~isempty(s.session) && ...
            ~(isnumeric(s.session) && isscalar(s.session) && s.session == round(s.session) && s.session >= 0)
        bad('subject.session must be a whole number from 0 (0 = training day), or empty to ask.');
    end
    if isfield(s, 'language') && ~isempty(s.language) && strlength(string(s.language)) > 0 && ...
            ~any(lower(string(s.language)) == ["e" "d"])
        bad('subject.language must be "e" or "d", or empty to ask (got "%s").', string(s.language));
    end
end
if ~isfield(cfg, 'markers') || ~isfield(cfg.markers, 'lsl') || ~islogical(cfg.markers.lsl)
    bad('markers.lsl must be true or false.');
end
if ~isfield(cfg.markers, 'requireRecorder') || ~islogical(cfg.markers.requireRecorder)
    bad('markers.requireRecorder must be true or false.');
end
end
