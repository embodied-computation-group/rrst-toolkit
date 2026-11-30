function stem = sessionFileStem(subNo, session, mock)
%SESSIONFILESTEM File name start for one session of one participant.
%   stem = sessionFileStem(subNo, session, mock)
%   sessionFileStem(1, 2, false) -> 'RRST_0001_s2'; mock -> 'MOCK_RRST_0001_s2'.
%   loadParams adds _<procedure>_<date>; endSession adds Aborted_ / Error_ / Tutorial_.
%   Session 0 is the pre-test training day (Micah, 2026-11-30): 'RRST_0001_s0'.
if ~(isscalar(session) && isnumeric(session) && session >= 0 && session == round(session))
    error('rrst:badSession', 'Session must be a whole number from 0 (got %s).', mat2str(session));
end
stem = sprintf('RRST_%04d_s%d', subNo, session);
if mock
    stem = ['MOCK_', stem];                 % never mistaken for real data
end
end
