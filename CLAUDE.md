# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

COMP 6411 – Comparative Study of Programming Languages, Concordia University.
**Student:** Santhosh Dayakar, 40302539 (solo submission).

Concurrent banking simulation in **Erlang** (OTP 27, standard library only — no external libraries).

## Compile and run

```bash
# Compile all three modules
erlc money.erl customer.erl bank.erl

# Run (graders supply their own c1.txt / b1.txt)
erl -noshell -run money start c1.txt b1.txt -s init stop
```

Input files use Erlang tuple syntax and are read with `file:consult/1`:
```
{jill,450}.      % customer: name, total loan objective
{rbc,800}.       % bank:     name, available funds
```

## Deliverables (for submission zip)

`project_Dayakar_Santhosh_40302539.zip` containing:
- `money.erl`, `customer.erl`, `bank.erl`, `README.txt`
- Do **not** include data files — graders provide their own.

## Architecture

Three Erlang modules, one process per entity:

| File | Role | Key behaviour |
|---|---|---|
| `money.erl` | Master process & entry point | Only process that does I/O; spawns banks then customers; drives shutdown |
| `bank.erl` | One process per bank | Registers by atom name; approves/denies loans; never does I/O |
| `customer.erl` | One process per customer | Seeds RNG; sleeps 200 ms to let banks start; loops until done |

### Message protocol

```
customer  →  bank    {loan_request, CustomerPid, CustomerName, Amount}
bank      →  master  {log_bank,     BankName, approved|denied, Amount, CustomerName}
bank      →  customer{loan_response, BankName, approved|denied, Amount}
customer  →  master  {log_customer, CustomerName, Amount, BankName}
customer  →  master  {customer_done, Name, Objective, Received}
master    →  bank    {shutdown}
bank      →  master  {bank_done, Name, Original, FinalBalance}
```

### Shutdown sequence

1. `master_loop` counts `customer_done` messages down to zero.
2. Master sends `{shutdown}` to every registered bank.
3. `collect_banks` waits for `{bank_done, ...}` from each bank (also drains any straggling `log_bank` messages so the transaction log is complete before the report prints).
4. `print_report` prints the final summary, then `start/1` returns and `-s init stop` shuts down the VM.

### Banking rules (enforced in `customer.erl`)

- Each request: random $1–min(50, remaining).
- Sleep 10–100 ms before each request.
- Bank denies if `Amount > Balance`. Customer permanently removes that bank from its list and never retries a smaller amount there.
- Customer terminates when `Remaining = 0` or `Banks = []`.

### Output format

```
** The financial market is opening for the day **

Starting transaction log...

? <customer> requests a loan of <N> dollar(s) from the <bank> bank
$ The <bank> bank approves a loan of <N> dollar(s) to <customer>
$ The <bank> bank denies  a loan of <N> dollar(s) to <customer>

** Banking Report **

Customers:
 <name>: objective <N>, received <M>
 -----
 Total: objective <X>, received <Y>

Banks:
 <name>: original <N>, balance <M>
 -----
 Total: original <X>, loaned <Y>

The financial market is closing for the day...
```

**Invariant:** `Total loaned by banks == Total received by customers`.
