/* User Defined Types */

// payload type associated with the eWithDrawReq, where `source`: client sending the withdraw request,
// `accountId`: account to withdraw from, `amount`: amount to withdraw, and `rId`: unique
// request Id associated with each request.
type tWithDrawReq = (source: Client, accountId: int, amount: int, rId:int);

// payload type associated with the eWithDrawResp, where `status`: response status (below),
// `accountId`: account withdrawn from, `balance`: bank balance after withdrawal, and
// `rId`: request id for which this is the response.
type tWithDrawResp = (status: tWithDrawRespStatus, accountId: int, balance: int, rId: int);

// payload type associated with the eDepositReq, where `source`: client sending the deposit request,
// `accountId`: account to deposit to, `amount`: amount to deposit, and `rId`: unique
// request Id associated with each request.
type tDepositReq = (source: Client, accountId: int, amount: int, rId: int);

// payload type associated with the eDepositResp, where `status`: response status (below),
// `accountId`: account deposit to, `balance`: bank balance after deposit, and
// `rId`: request id for which this is the response.
type tDepositResp = (status: tDepositRespStatus, accountId: int, balance: int, rId: int);


// enum representing the response status for the withdraw request
enum tWithDrawRespStatus {
  WITHDRAW_SUCCESS,
  WITHDRAW_ERROR
}

// enum representing the response status for the deposit request
enum tDepositRespStatus {
  DEPOSIT_SUCCESS,
  DEPOSIT_ERROR
}

// event: withdraw request (from client to bank server)
event eWithDrawReq : tWithDrawReq;
// event: withdraw response (from bank server to client)
event eWithDrawResp: tWithDrawResp;

// event: deposit request (from client to bank server)
event eDepositReq : tDepositReq ;
// event: deposit response (from bank server to client)
event eDepositResp : tDepositResp;


machine Client
{
  var server : BankServer;
  var accountId: int;
  var nextReqId : int;
  var numOfWithdrawOps: int;
  var currentBalance: int;

  start state Init {

    entry (input : (serv : BankServer, accountId: int, balance : int))
    {
      server = input.serv;
      currentBalance =  input.balance;
      accountId = input.accountId;
      // hacky: we would like request id's to be unique across all requests from clients
      nextReqId = accountId*100 + 1; // each client has a unique account id
      goto WithdrawMoney;
    }
  }

  state WithdrawMoney {
    entry {
      // If current balance is <= 10 then we need more deposits before any more withdrawal
      if(currentBalance <= 10)
        goto NoMoneyToWithDraw;

      // send withdraw request to the bank for a random amount between (1 to current balance + 1)
      send server, eWithDrawReq, (source = this, accountId = accountId, amount = WithdrawAmount(), rId = nextReqId);
      nextReqId = nextReqId + 1;
    }

    on eWithDrawResp do (resp: tWithDrawResp) {
      // bank always ensures that a client has atleast 10 dollars in the account
      assert resp.balance >= 10, "Bank balance must be greater than 10!!";
      if(resp.status == WITHDRAW_SUCCESS) // withdraw succeeded
      {
        print format ("Withdrawal with rId = {0} succeeded, new account balance = {1}", resp.rId, resp.balance);
        currentBalance = resp.balance;
      }
      else // withdraw failed
      {
        // if withdraw failed then the account balance must remain the same
        assert currentBalance == resp.balance,
          format ("Withdraw failed BUT the account balance changed! client thinks: {0}, bank balance: {1}", currentBalance, resp.balance);
        print format ("Withdrawal with rId = {0} failed, account balance = {1}", resp.rId, resp.balance);
      }

      if (currentBalance > 10)
/* Hint 3: Reduce the number of times WithdrawAmount() is called by changing the above line to the following:
      if (currentBalance > 10 && nextReqId < (accountId*100 + 5))
*/
      {
        print format ("Still have account balance = {0}, lets try and withdraw more", currentBalance);
        goto WithdrawMoney;
      }
    }
  }

  state DepositMoney {
    entry {
      // send deposit request to the bank for a random amount between (1 to current balance + 1)
      send server, eDepositReq, (source = this, accountId = accountId, amount = DepositAmount(), rId = nextReqId);
      nextReqId = nextReqId + 1;
    }

    on eDepositResp do (resp: tDepositResp) {
       // bank always ensures that a client has atleast 10 dollars in the account
      assert resp.balance >= 10, "Bank balance must be greater than 10!!";
      if(resp.status == DEPOSIT_SUCCESS)
      {
        print format ("Deposit with rId = {0} succeeded, new account balance = {1}", resp.rId, resp.balance);
      }
      else 
      {
        // if deposit failed then the account balance must remain the same
        assert currentBalance == resp.balance,
          format ("Deposit failed BUT the account balance changed! client thinks: {0}, bank balance: {1}", currentBalance, resp.balance);
        print format ("Deposit with rId = {0} failed, account balance = {1}", resp.rId, resp.balance);
      }

      if (currentBalance < 10) 
      {
        print format ("Account balance is still low = {0}, lets try and deposit more", currentBalance);
        goto DepositMoney;
      }
      else
      {
        print format ("Account balance is already enough = {0}, lets try to withdraw now", currentBalance);
        goto WithdrawMoney;
      }
    }
  }

  // function that returns a random integer between (1 to current balance + 1)
  fun WithdrawAmount() : int {
    return choose(currentBalance) + 1;
/* Hint 2: Reduce the number of choices by changing the above line to the following:
    return ((choose(5) * currentBalance) / 4) + 1;
*/
  }

  // function that returns a random integer between (1 to current balance + 1)
  fun DepositAmount() : int {
    return choose(currentBalance) + 1;
  }


  state NoMoneyToWithDraw {
    entry {
      // if I am here then the amount of money in my account should be exactly 10
      assert currentBalance == 10, "Hmm, I still have money that I can withdraw but I have reached NoMoneyToWithDraw state!";
      print format ("No Money to withdraw, let's try to deposit!");
      goto DepositMoney;
    }
  }
}
