-module(money).
-export([start/1]).

start(Args) ->
    CustomerFile = lists:nth(1, Args),
    BankFile     = lists:nth(2, Args),
    {ok, CustomerInfo} = file:consult(CustomerFile),
    {ok, BankInfo}     = file:consult(BankFile),

    io:format("** The financial market is opening for the day **~n~n"),
    io:format("Starting transaction log...~n~n"),

    MasterPid = self(),

    lists:foreach(fun({Name, Balance}) ->
        spawn(bank, start, [Name, Balance, MasterPid])
    end, BankInfo),

    BankNames = [Name || {Name, _} <- BankInfo],

    lists:foreach(fun({Name, Objective}) ->
        spawn(customer, start, [Name, Objective, BankNames, MasterPid])
    end, CustomerInfo),

    master_loop(length(CustomerInfo), #{}, BankNames, CustomerInfo, BankInfo).


%% All customers done: shut down every bank, then collect their final balances.
master_loop(0, CustomerResults, BankNames, CustomerInfo, BankInfo) ->
    lists:foreach(fun(Name) ->
        whereis(Name) ! {shutdown}
    end, BankNames),
    collect_banks(length(BankInfo), #{}, CustomerResults, CustomerInfo, BankInfo);

master_loop(N, CustomerResults, BankNames, CustomerInfo, BankInfo) ->
    receive
        {log_customer, CustomerName, Amount, BankName} ->
            io:format("? ~w requests a loan of ~w dollar(s) from the ~w bank~n",
                      [CustomerName, Amount, BankName]),
            master_loop(N, CustomerResults, BankNames, CustomerInfo, BankInfo);

        {log_bank, BankName, approved, Amount, CustomerName} ->
            io:format("$ The ~w bank approves a loan of ~w dollar(s) to ~w~n",
                      [BankName, Amount, CustomerName]),
            master_loop(N, CustomerResults, BankNames, CustomerInfo, BankInfo);

        {log_bank, BankName, denied, Amount, CustomerName} ->
            io:format("$ The ~w bank denies a loan of ~w dollar(s) to ~w~n",
                      [BankName, Amount, CustomerName]),
            master_loop(N, CustomerResults, BankNames, CustomerInfo, BankInfo);

        {customer_done, Name, Objective, Received} ->
            NewResults = maps:put(Name, {Objective, Received}, CustomerResults),
            master_loop(N - 1, NewResults, BankNames, CustomerInfo, BankInfo)
    end.


%% Collect bank_done reports; also drain any straggling log_bank messages so
%% they appear in the log before the final report is printed.
collect_banks(0, BankResults, CustomerResults, CustomerInfo, BankInfo) ->
    print_report(CustomerResults, BankResults, CustomerInfo, BankInfo);

collect_banks(N, BankResults, CustomerResults, CustomerInfo, BankInfo) ->
    receive
        {log_bank, BankName, approved, Amount, CustomerName} ->
            io:format("$ The ~w bank approves a loan of ~w dollar(s) to ~w~n",
                      [BankName, Amount, CustomerName]),
            collect_banks(N, BankResults, CustomerResults, CustomerInfo, BankInfo);

        {log_bank, BankName, denied, Amount, CustomerName} ->
            io:format("$ The ~w bank denies a loan of ~w dollar(s) to ~w~n",
                      [BankName, Amount, CustomerName]),
            collect_banks(N, BankResults, CustomerResults, CustomerInfo, BankInfo);

        {bank_done, Name, Original, Balance} ->
            NewResults = maps:put(Name, {Original, Balance}, BankResults),
            collect_banks(N - 1, NewResults, CustomerResults, CustomerInfo, BankInfo)
    end.


print_report(CustomerResults, BankResults, CustomerInfo, BankInfo) ->
    io:format("~n** Banking Report **~n~nCustomers:~n"),
    {TotalObj, TotalRec} = lists:foldl(
        fun({Name, _}, {AccObj, AccRec}) ->
            {Obj, Rec} = maps:get(Name, CustomerResults),
            io:format(" ~w: objective ~w, received ~w~n", [Name, Obj, Rec]),
            {AccObj + Obj, AccRec + Rec}
        end, {0, 0}, CustomerInfo),
    io:format(" -----~n Total: objective ~w, received ~w~n~nBanks:~n",
              [TotalObj, TotalRec]),
    {TotalOrig, TotalLoaned} = lists:foldl(
        fun({Name, _}, {AccOrig, AccLoaned}) ->
            {Orig, Bal} = maps:get(Name, BankResults),
            io:format(" ~w: original ~w, balance ~w~n", [Name, Orig, Bal]),
            {AccOrig + Orig, AccLoaned + (Orig - Bal)}
        end, {0, 0}, BankInfo),
    io:format(" -----~n Total: original ~w, loaned ~w~n~nThe financial market is closing for the day...~n",
              [TotalOrig, TotalLoaned]).
