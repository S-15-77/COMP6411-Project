-module(customer).
-export([start/4]).

start(Name, Objective, Banks, MasterPid) ->
    rand:seed(exsss),
    timer:sleep(200),
    loop(Name, Objective, Objective, Banks, MasterPid).

%% Customer received all requested money - done.
loop(Name, Objective, 0, _Banks, MasterPid) ->
    MasterPid ! {customer_done, Name, Objective, Objective};

%% No banks left to borrow from - done with whatever was received.
loop(Name, Objective, Remaining, [], MasterPid) ->
    MasterPid ! {customer_done, Name, Objective, Objective - Remaining};

%% Still has remaining balance and available banks.
loop(Name, Objective, Remaining, Banks, MasterPid) ->
    timer:sleep(rand:uniform(91) + 9),
    BankIdx  = rand:uniform(length(Banks)),
    BankName = lists:nth(BankIdx, Banks),
    MaxLoan  = min(50, Remaining),
    Amount   = rand:uniform(MaxLoan),
    BankPid  = whereis(BankName),
    BankPid ! {loan_request, self(), Name, Amount},
    MasterPid ! {log_customer, Name, Amount, BankName},
    receive
        {loan_response, BankName, approved, Amount} ->
            loop(Name, Objective, Remaining - Amount, Banks, MasterPid);
        {loan_response, BankName, denied, Amount} ->
            NewBanks = lists:delete(BankName, Banks),
            loop(Name, Objective, Remaining, NewBanks, MasterPid)
    end.
