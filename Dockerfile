FROM erlang:27

WORKDIR /app

COPY money.erl customer.erl bank.erl c1.txt b1.txt ./

RUN erlc money.erl customer.erl bank.erl

CMD ["erl", "-noshell", "-run", "money", "start", "c1.txt", "b1.txt", "-s", "init", "stop"]
