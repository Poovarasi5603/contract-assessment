pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //


  mapping(address => mapping(address => uint256)) private _allowances;

    address[] private holders;
    mapping(address => bool) private isHolder;
    mapping(address => uint256) private holderIndex;

    mapping(address => uint256) private dividends;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner,address indexed spender,uint256 value);

    // IERC20

    function allowance(address owner, address spender)
        external
        view
        override
        returns (uint256)
    {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 value)
        external
        override
        returns (bool)
    {
        _allowances[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transfer(address to, uint256 value)
        external
        override
        returns (bool)
    {
        require(balanceOf[msg.sender] >= value);

        balanceOf[msg.sender] = balanceOf[msg.sender].sub(value);
        balanceOf[to] = balanceOf[to].add(value);

        _addHolder(to);
        _cleanupHolder(msg.sender);

        emit Transfer(msg.sender, to, value);
        return true;
    }

    function transferFrom(address from,address to,uint256 value)
        external
        override
        returns (bool)
    {
        require(balanceOf[from] >= value);
        require(_allowances[from][msg.sender] >= value);

        _allowances[from][msg.sender] =
            _allowances[from][msg.sender].sub(value);

        balanceOf[from] = balanceOf[from].sub(value);
        balanceOf[to] = balanceOf[to].add(value);

        _addHolder(to);
        _cleanupHolder(from);

        emit Transfer(from,to,value);
        return true;
    }

    // Mint

    function mint() external payable override {
        require(msg.value > 0);

        totalSupply = totalSupply.add(msg.value);
        balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);

        _addHolder(msg.sender);

        emit Transfer(address(0), msg.sender, msg.value);
    }

    // Burn -> sends ETH

    function burn(address payable dest) external override {
        uint256 amount = balanceOf[msg.sender];
        require(amount > 0);

        balanceOf[msg.sender] = 0;
        totalSupply = totalSupply.sub(amount);

        _cleanupHolder(msg.sender);

        dest.transfer(amount);

        emit Transfer(msg.sender, address(0), amount);
    }

    // Holders

    function getNumTokenHolders()
        external
        view
        override
        returns (uint256)
    {
        return holders.length;
    }

    function getTokenHolder(uint256 index)
        external
        view
        override
        returns (address)
    {
        require(index > 0 && index <= holders.length);
        return holders[index - 1];
    }

    // Dividends

    function recordDividend() external payable override {
        require(msg.value > 0);
        require(totalSupply > 0);

        for(uint256 i=0;i<holders.length;i++){
            address holder = holders[i];

            uint256 share =
                msg.value.mul(balanceOf[holder]).div(totalSupply);

            dividends[holder] =
                dividends[holder].add(share);
        }
    }

    function getWithdrawableDividend(address payee)
        external
        view
        override
        returns (uint256)
    {
        return dividends[payee];
    }

    function withdrawDividend(address payable dest)
        external
        override
    {
        uint256 amount = dividends[msg.sender];
        require(amount > 0);

        dividends[msg.sender] = 0;

        dest.transfer(amount);
    }

    // Internal

    function _addHolder(address holder) internal {
        if(!isHolder[holder] && balanceOf[holder] > 0){
            isHolder[holder] = true;
            holderIndex[holder] = holders.length;
            holders.push(holder);
        }
    }

    function _removeHolder(address holder) internal {
        uint256 index = holderIndex[holder];
        uint256 lastIndex = holders.length - 1;

        if(index != lastIndex){
            address last = holders[lastIndex];
            holders[index] = last;
            holderIndex[last] = index;
        }

        holders.pop();

        delete holderIndex[holder];
        delete isHolder[holder];
    }

    function _cleanupHolder(address holder) internal {
        if(balanceOf[holder] == 0 && isHolder[holder]){
            _removeHolder(holder);
        }
    }
}