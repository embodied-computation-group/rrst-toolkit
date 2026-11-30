function respiroceptionReminder(scr, keys, vars, stim, cfg)
%respiroceptionReminder(scr, keys, vars, stim, cfg)
%
% Test-day reminder (cfg.tutorialMode = "reminder"; Micah, 2026-11-30): participants did the full
% tutorial on the pre-test day, so before the main task they only get a chance to remember how to
% respond:
%   1. one screen: "This is exactly the task you practised on the pre-test day."
%   2. the practice trials of the tutorial's part 4, in the normal format (two breaths, response,
%      confidence rating, no feedback), at cfg.tutorial.reminderStimuli in the breaths
%      cfg.tutorial.reminderStimInAlt; the wedge rests between trials as usual
%   3. "Are you ready?" for the experimenter: R repeats the trials (marker tutorial_reminder_repeat),
%      SPACE goes on to the main task.
% Nothing is saved as task data. Esc returns at once (main.m then rests the wedge, as after the
% tutorial). Markers: tutorial_reminder_start, tutorial_reminder_repeat, tutorial_reminder_end
% (inside main.m's tutorial_start ... tutorial_end).

levels = cfg.tutorial.reminderStimuli;
alts   = cfg.tutorial.reminderStimInAlt;

% English only ({{REMINDER_TEXT_DA}}: no Danish text yet; the field sessions run in English).
intro = 'This is exactly the task you practised on the pre-test day. \n \n First a few practice trials, to remind you how to respond. \n \n \n \n Press ''SPACE'' to continue.';
ready   = 'Are you ready? \n \n \n \n Experimenter: press SPACE to start the task, \n \n or R to repeat the practice trials.';
getReady = 'Get ready...';
rKey = KbName('r');

rrstMarker('tutorial_reminder_start');
pause(0.200);
[~, ~, keys.KeyCode] = KbCheck;
showInstruction(scr, keys, intro);

nRounds = 1;
while true
    for k = 1:numel(levels)
        if practiceTrial(scr, keys, vars, stim, levels(k), alts(k), vars.ITI(k), getReady)
            return      % Esc
        end
    end
    % Experimenter: R repeats, SPACE continues (Esc returns)
    Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
    DrawFormattedText(scr.win, ready, 'center', 'center', scr.TextColour);
    Screen('Flip', scr.win);
    KbReleaseWait;
    while true
        [~, ~, keyCode] = KbCheck;
        GetMouse;                           % keeps the window responsive
        if keyCode(keys.Escape), return; end
        if keyCode(rKey) || keyCode(keys.Space), break; end
        WaitSecs(0.001);
    end
    if keyCode(rKey)
        nRounds = nRounds + 1;
        rrstMarker('tutorial_reminder_repeat');
        fprintf('Reminder: repeat (round %d)\n', nRounds);
        KbReleaseWait;
        continue
    end
    break
end
rrstMarker('tutorial_reminder_end');
fprintf('Reminder: done after %d round(s) of %d trials\n', nRounds, numel(levels));
KbReleaseWait;
end


function aborted = practiceTrial(scr, keys, vars, stim, level, alt, iti, getReady)
% One practice trial as in respiroceptionTutorial part 4: the level in breath alt, nothing in the
% other, response, confidence rating, then rest and the ITI. true = Esc.
aborted = true;

Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
DrawFormattedText(scr.win, getReady, 'center', 'center', scr.TextColour);
Screen('Flip', scr.win);
pause(2);

for thisAlt = 1:2
    if vars.RRSTdevice == 1
        if alt == thisAlt
            stim.present(level);
        else
            stim.null();
        end
    end
    tRemaining = vars.ISI;
    counterText = strcat(vars.InstructionPrepare, num2str(tRemaining), ' sec.');
    Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
    DrawFormattedText(scr.win, counterText, 'center', 'center', scr.TextColour);
    [~, ISIstart] = Screen('Flip', scr.win);
    while (GetSecs - ISIstart) <= vars.ISI
        tRemaining = round(vars.ISI - (GetSecs - ISIstart));
        counterText = strcat(vars.InstructionPrepare, num2str(tRemaining), ' sec.');
        Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
        DrawFormattedText(scr.win, counterText, 'center', 'center', scr.TextColour);
        Screen('Flip', scr.win);
        if keys.KeyCode(keys.Escape) == 1
            return
        end
        [~, ~, keys.KeyCode] = KbCheck;
        WaitSecs(0.001);
    end
    if thisAlt == 1
        vars.InstructionInhale = vars.InstructionInhale1;
        vars.switchColour = 0;
    else
        vars.InstructionInhale = vars.InstructionInhale2;
        vars.switchColour = 1;
    end
    [scr, vars] = showExpandingRingGenerated(scr, vars);
    if vars.abortFlag, return; end
end

pause(0.4);
Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
DrawFormattedText(scr.win, vars.InstructionQ, 'center', 3*scr.height/4, scr.TextColour);
[~, vars.StartRT] = Screen('Flip', scr.win);
r = getResponse(keys, scr, vars);
if r.abortFlag, return; end
if vars.RRSTdevice == 1
    stim.null();
    pause(0.5);
end
r = getConfidence(keys, scr, vars);
if r.abortFlag, return; end
pause(0.2);

if vars.RRSTdevice == 1
    stim.rest();
end
Screen('FillRect', scr.win, scr.BackgroundGray, scr.winRect);
[~, StartITI] = Screen('Flip', scr.win);
while (GetSecs - StartITI) <= iti
    [~, ~, keyCode] = KbCheck;
    if keyCode(keys.Escape), return; end
    WaitSecs(0.001);
end
aborted = false;
end
