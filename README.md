# 📝 Blockchain Poetry Registry

An immutable poetry registry built on the Stacks blockchain using Clarity smart contracts. Store your verses forever with timestamped, tamper-proof submissions! ✨

## 🌟 Features

- **📜 Submit Poetry**: Store poems with title and content permanently on-chain
- **⏰ Timestamped Entries**: Each poem includes block height and timestamp  
- **👤 Author Tracking**: View all poems by specific authors
- **❤️ Like System**: Readers can like their favorite poems
- **👁️ View Counter**: Track poem popularity with view counts
- **🔍 Search Function**: Find poems by title keywords
- **⭐ Featured Poems**: Contract owner can highlight exceptional works
- **📄 Pagination Support**: Browse large collections efficiently

## 🚀 Quick Start

### Deploying the Contract

```bash
clarinet deploy --testnet
```

### 📝 Submit a New Poem

```clarity
(contract-call? .Blockchain-Poetry-Registry submit-poem 
    "Moonlit Dreams" 
    u"Under starry skies so bright, Dreams take flight in lunar light")
```

### 📖 Read a Poem

```clarity
(contract-call? .Blockchain-Poetry-Registry view-poem u1)
```

### ❤️ Like a Poem

```clarity
(contract-call? .Blockchain-Poetry-Registry like-poem u1)
```

## 🔧 Available Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `submit-poem` | 📝 Submit a new poem | `title` (string-ascii 100), `content` (string-utf8 1000) |
| `like-poem` | ❤️ Like a poem | `poem-id` (uint) |
| `view-poem` | 👁️ View poem (increments counter) | `poem-id` (uint) |
| `feature-poem` | ⭐ Mark poem as featured (owner only) | `poem-id` (uint) |
| `transfer-ownership` | 👑 Transfer contract ownership | `new-owner` (principal) |

### Read-Only Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `get-poem` | 📖 Retrieve poem data | `poem-id` (uint) |
| `get-poem-metadata` | 📊 Get likes, views, featured status | `poem-id` (uint) |
| `get-author-poems` | 👤 Get all poems by author | `author` (principal) |
| `get-total-poems` | 📈 Get total number of submitted poems | None |
| `get-poems-by-author-paginated` | 📄 Get author poems with pagination | `author` (principal), `offset` (uint), `limit` (uint) |
| `search-poems-by-title` | 🔍 Search poems by title | `search-term` (string-ascii 100) |

## 📊 Data Structures

### Poem Entry
```clarity
{
  title: (string-ascii 100),
  content: (string-utf8 1000), 
  author: principal,
  timestamp: uint,
  block-height: uint
}
```

### Poem Metadata
```clarity
{
  likes: uint,
  views: uint,
  featured: bool
}
```

## 🔒 Error Codes

- `u100` - ERR_INVALID_POEM
- `u101` - ERR_POEM_NOT_FOUND  
- `u102` - ERR_UNAUTHORIZED
- `u103` - ERR_INVALID_INPUT

## 🌐 Example Usage

```clarity
;; Submit a haiku
(contract-call? .Blockchain-Poetry-Registry submit-poem 
    "Digital Haiku"
    u"Code flows like rivers
    Blockchain stores our poetry  
    Forever preserved")

;; Check poem metadata
(contract-call? .Blockchain-Poetry-Registry get-poem-metadata u1)

;; Search for poems about "love"
(contract-call? .Blockchain-Poetry-Registry search-poems-by-title "love")
```

## 🏗️ Technical Details

- **Maximum title length**: 100 ASCII characters
- **Maximum content length**: 1000 UTF-8 characters  
- **Maximum poems per author**: 100
- **Immutable storage**: Once submitted, poems cannot be modified
- **Gas efficient**: Optimized for minimal transaction costs

## 📜 License

MIT License - Share your poetry freely! 🎭

---

*Built with ❤️ for the poetry community on Stacks blockchain*
