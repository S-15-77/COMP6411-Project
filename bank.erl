-module(bank).
-export([start/3]).

start(Name, Balance, MasterPid) ->
    register(Name, self()),
    loop(Name, Balance, Balance, MasterPid).

loop(Name, Original, Balance, MasterPid) ->
    receive
        {loan_request, CustomerPid, CustomerName, Amount} ->
            if Amount =< Balance ->
                MasterPid ! {log_bank, Name, approved, Amount, CustomerName},
                CustomerPid ! {loan_response, Name, approved, Amount},
                loop(Name, Original, Balance - Amount, MasterPid);
            true ->
                MasterPid ! {log_bank, Name, denied, Amount, CustomerName},
                CustomerPid ! {loan_response, Name, denied, Amount},
                loop(Name, Original, Balance, MasterPid)
            end;
        {shutdown} ->
            MasterPid ! {bank_done, Name, Original, Balance}
    end.
