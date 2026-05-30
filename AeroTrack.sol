// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract AeroTrack {

    enum PartStatus { Manufactured, InTransit, Installed, Retired }

    struct Part {
        uint256 serialNumber;
        string partName;
        address manufacturer;
        address currentOwner;
        PartStatus status;
        bool exists;
    }

    address public regulatoryAuthority;
    mapping(uint256 => Part) public parts;

    event PartManufactured(uint256 indexed serialNumber, string partName, address manufacturer);
    event OwnershipTransferred(uint256 indexed serialNumber, address oldOwner, address newOwner);
    event MaintenanceLogged(uint256 indexed serialNumber, address mechanic, string report);

    constructor() {
        regulatoryAuthority = msg.sender;
    }
}
// --- MODIFIERS ---

modifier onlyAuthority() {
    require(msg.sender == regulatoryAuthority, "Error: Not the Authority.");
    _;
}

modifier partExists(uint256 _serialNumber) {
    require(parts[_serialNumber].exists == true, "Error: Part does not exist.");
    _;
}

modifier onlyPartOwner(uint256 _serialNumber) {
    require(parts[_serialNumber].currentOwner == msg.sender, "Error: Not the owner.");
    _;
}
// --- CORE FUNCTIONS ---

function manufacturePart(uint256 _serialNumber, string memory _partName) public {
    require(parts[_serialNumber].exists == false, "Error: Serial Number taken!");

    parts[_serialNumber] = Part({
        serialNumber: _serialNumber,
        partName: _partName,
        manufacturer: msg.sender,
        currentOwner: msg.sender,
        status: PartStatus.Manufactured,
        exists: true
    });

    emit PartManufactured(_serialNumber, _partName, msg.sender);
}

function transferPart(uint256 _serialNumber, address _newOwner)
    public
    partExists(_serialNumber)
    onlyPartOwner(_serialNumber)
{
    require(_newOwner != address(0), "Error: Invalid address.");

    address oldOwner = parts[_serialNumber].currentOwner;
    parts[_serialNumber].currentOwner = _newOwner;
    parts[_serialNumber].status = PartStatus.InTransit;

    emit OwnershipTransferred(_serialNumber, oldOwner, _newOwner);
}
// --- MAINTENANCE FUNCTION ---

function logMaintenance(uint256 _serialNumber, string memory _report)
    public
    partExists(_serialNumber)
    onlyPartOwner(_serialNumber)
{
    emit MaintenanceLogged(_serialNumber, msg.sender, _report);
    parts[_serialNumber].status = PartStatus.Installed;
}