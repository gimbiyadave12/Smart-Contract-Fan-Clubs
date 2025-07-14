# 🎵 Smart Contract Fan Clubs

A Clarity smart contract that enables artists to create exclusive fan clubs through NFT memberships, unlocking premium content, early releases, and DAO-based creative input rights.

## 🚀 Features

- **🎨 Club Creation**: Artists can create exclusive fan clubs with customizable membership limits and pricing
- **🎫 NFT Membership**: Fans receive unique NFTs representing their club membership
- **🔐 Exclusive Content**: Access to premium content releases and early access materials
- **🗳️ DAO Governance**: Members can create proposals and vote on creative decisions
- **💰 Revenue Sharing**: Direct payments from fans to artists through membership fees
- **⚡ Early Access**: Premium content with time-gated access for members

## 📋 Contract Functions

### 🎭 Club Management
- `create-club`: Artists create new fan clubs with custom parameters
- `join-club`: Fans purchase membership NFTs to join clubs
- `toggle-club-status`: Artists can activate/deactivate their clubs

### 📝 Content Releases
- `release-content`: Artists publish exclusive content for club members
- `can-access-content`: Check if a member can access specific content

### 🏛️ DAO Governance
- `create-proposal`: Members create proposals for club decisions
- `vote-on-proposal`: Members vote on proposals using their voting power

### 👀 Read-Only Functions
- `get-club-info`: Retrieve club details and statistics
- `get-member-info`: Get member data including token ID and voting power
- `get-content-release`: Access content release information
- `get-proposal-info`: View proposal details and voting results
- `is-club-member`: Check membership status

## 🛠️ Usage Examples

### Creating a Fan Club
```clarity
(contract-call? .Smart-Contract-Fan-Clubs create-club 
  "Taylor Swift VIP Club" 
  "Exclusive access to unreleased music and behind-the-scenes content" 
  u1000 
  u5000000)
```

### Joining a Club
```clarity
(contract-call? .Smart-Contract-Fan-Clubs join-club u1)
```

### Releasing Content
```clarity
(contract-call? .Smart-Contract-Fan-Clubs release-content 
  u1 
  "Unreleased Track Preview" 
  "QmX1Y2Z3..." 
  "audio" 
  true)
```

### Creating a Proposal
```clarity
(contract-call? .Smart-Contract-Fan-Clubs create-proposal 
  u1 
  "Next Album Theme" 
  "Should the next album focus on acoustic or electronic sounds?" 
  u1008)
```

### Voting on Proposals
```clarity
(contract-call? .Smart-Contract-Fan-Clubs vote-on-proposal u1 true)
```

## 💎 NFT Benefits

Each club membership NFT provides:
- ✅ Access to exclusive content releases
- ✅ Voting rights in club governance
- ✅ Early access to new releases (144 blocks early access)
- ✅ Direct connection with artists
- ✅ Transferable membership rights

## 🔧 Configuration

- **Club Creation Fee**: 1 STX (configurable by contract owner)
- **Voting Period**: Customizable per proposal
- **Early Access Period**: 144 blocks (approximately 24 hours)
- **Membership Pricing**: Set by individual artists

## 🏗️ Development

### Prerequisites
- Clarinet CLI
- Stacks wallet for testing

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --network testnet
```

## 🤝 How It Works

1. **🎨 Artist Registration**: Artists create clubs with custom parameters
2. **🎫 Fan Membership**: Fans purchase NFT memberships with STX
3. **📱 Content Access**: Members access exclusive content using their NFTs
4. **🗳️ Governance**: Members participate in DAO decisions affecting the club
5. **💰 Revenue Flow**: Direct payments from fans to artists

## 📊 Data Structures

- **Clubs**: Store artist info, membership limits, and pricing
- **Members**: Track NFT ownership and voting power
- **Content**: Manage releases with access controls
- **Proposals**: Handle DAO governance and voting

## 🔒 Security Features

- Membership verification through NFT ownership
- Time-locked voting periods
- Artist-only content publishing
- Duplicate vote prevention
- Access control for all functions

## 🎯 Use Cases

- **Musicians**: Exclusive album previews and fan input on creative decisions
- **Artists**: Behind-the-scenes content and collaborative art projects
- **Content Creators**: Premium content access and community governance
- **Influencers**: VIP experiences and direct fan engagement

---

*Built with ❤️ using Clarity smart contracts on the Stacks blockchain*
