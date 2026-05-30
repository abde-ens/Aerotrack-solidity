// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract AeroTrackPlus {

    // ═══ ENUMS & STRUCTS ═══════════════════════════════

    enum PartStatus {
        Manufactured, InTransit, Installed, Retired
    }

    // Fiche d'identité d'un fabricant certifié
    struct Manufacturer {
        string  companyName;   // Ex: "Boeing", "Airbus"
        bool    isApproved;    // true = certifié par FAA
        uint256 approvedAt;    // Timestamp d'approbation
    }

    struct Part {
        uint256    serialNumber;
        string     partName;
        address    manufacturer;
        string     manufacturerName; // Nom stocké au moment de création
        address    currentOwner;
        PartStatus status;
        bool       exists;
    }

    // ═══ STATE VARIABLES ═══════════════════════════════

    address public regulatoryAuthority;

    // Registre DID : adresse → fiche fabricant
    mapping(address => Manufacturer) public manufacturers;

    // Registre pièces : serial → pièce
    mapping(uint256 => Part) public parts;

    // ═══ EVENTS ════════════════════════════════════════

    event ManufacturerApproved(
        address indexed manufacturer,
        string companyName
    );
    event ManufacturerRevoked(
        address indexed manufacturer
    );
    event PartManufactured(
        uint256 indexed serialNumber,
        string partName,
        address manufacturer,
        string manufacturerName
    );
    event OwnershipTransferred(
        uint256 indexed serialNumber,
        address oldOwner,
        address newOwner
    );
    event MaintenanceLogged(
        uint256 indexed serialNumber,
        address mechanic,
        string report
    );

    // ═══ CONSTRUCTOR ═══════════════════════════════════

    constructor() {
        regulatoryAuthority = msg.sender;
    }

    // ═══ MODIFIERS ═════════════════════════════════════

    modifier onlyAuthority() {
        require(msg.sender == regulatoryAuthority,
                "Not the regulatory authority.");
        _;
    }

    modifier onlyCertifiedManufacturer() {
        require(manufacturers[msg.sender].isApproved == true,
                "Not a certified manufacturer.");
        _;
    }

    modifier partExists(uint256 _sn) {
        require(parts[_sn].exists == true,
                "Part not found.");
        _;
    }

    modifier onlyPartOwner(uint256 _sn) {
        require(parts[_sn].currentOwner == msg.sender,
                "Not the owner.");
        _;
    }

    // ═══ DID FUNCTIONS — gestion des fabricants ════════

    // Appelée par la FAA pour certifier un fabricant
    function approveManufacturer(
        address _manufacturer,
        string memory _companyName
    ) public onlyAuthority {
        require(_manufacturer != address(0),
                "Invalid address.");
        require(!manufacturers[_manufacturer].isApproved,
                "Already approved.");

        manufacturers[_manufacturer] = Manufacturer({
            companyName : _companyName,
            isApproved  : true,
            approvedAt  : block.timestamp
        });

        emit ManufacturerApproved(_manufacturer, _companyName);
    }

    // Appelée par la FAA pour révoquer une certification
    function revokeManufacturer(address _manufacturer)
        public onlyAuthority
    {
        require(manufacturers[_manufacturer].isApproved,
                "Not currently approved.");
        manufacturers[_manufacturer].isApproved = false;
        emit ManufacturerRevoked(_manufacturer);
    }

    // Fonction lecture : vérifier si un fabricant est certifié
    function isManufacturerCertified(address _manufacturer)
        public view returns (bool, string memory)
    {
        Manufacturer memory m = manufacturers[_manufacturer];
        return (m.isApproved, m.companyName);
    }

    // ═══ CORE FUNCTIONS ════════════════════════════════

    function manufacturePart(
        uint256 _serialNumber,
        string memory _partName
    ) public onlyCertifiedManufacturer {
        require(!parts[_serialNumber].exists,
                "Serial Number taken!");

        string memory mName = manufacturers[msg.sender].companyName;

        parts[_serialNumber] = Part({
            serialNumber     : _serialNumber,
            partName         : _partName,
            manufacturer     : msg.sender,
            manufacturerName : mName,
            currentOwner     : msg.sender,
            status           : PartStatus.Manufactured,
            exists           : true
        });

        emit PartManufactured(_serialNumber, _partName,
                               msg.sender, mName);
    }

    function transferPart(uint256 _sn, address _newOwner)
        public partExists(_sn) onlyPartOwner(_sn)
    {
        require(_newOwner != address(0), "Invalid address.");
        address old = parts[_sn].currentOwner;
        parts[_sn].currentOwner = _newOwner;
        parts[_sn].status = PartStatus.InTransit;
        emit OwnershipTransferred(_sn, old, _newOwner);
    }

    function logMaintenance(uint256 _sn, string memory _report)
        public partExists(_sn) onlyPartOwner(_sn)
    {
        emit MaintenanceLogged(_sn, msg.sender, _report);
        parts[_sn].status = PartStatus.Installed;
    }
}