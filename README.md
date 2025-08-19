# Clarity Publishing System

A comprehensive Writing and Publishing Services system built with Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides a complete solution for managing the publishing lifecycle, from manuscript submission to royalty distribution. It enables transparent, decentralized publishing services with built-in collaboration tools and automated royalty management.

## Features

### Core Functionality
- **Manuscript Management**: Submit, review, and track manuscripts through the editorial process
- **Author Royalties**: Automated royalty calculations and distributions based on sales
- **Sales Tracking**: Transparent reporting of book sales and revenue distribution
- **Collaborative Writing**: Multi-author collaboration with contribution tracking
- **Publishing Registry**: Centralized registry of published works and metadata

### Key Benefits
- **Transparency**: All transactions and royalty distributions are recorded on-chain
- **Automation**: Smart contracts handle royalty calculations and payments automatically
- **Collaboration**: Built-in tools for multi-author projects and editorial workflows
- **Self-Publishing**: Independent authors can publish directly without intermediaries
- **Rights Management**: Clear ownership and licensing terms stored immutably

## Smart Contracts

### 1. Manuscript Manager (`manuscript-manager.clar`)
Handles manuscript submissions, editorial workflow, and publication status tracking.

**Key Functions:**
- `submit-manuscript`: Submit a new manuscript for review
- `update-status`: Update manuscript status (submitted, under-review, accepted, published)
- `assign-editor`: Assign an editor to a manuscript
- `get-manuscript-info`: Retrieve manuscript details and status

### 2. Author Royalties (`author-royalties.clar`)
Manages royalty rates, calculations, and automated distributions.

**Key Functions:**
- `set-royalty-rate`: Define royalty percentage for authors
- `calculate-royalties`: Compute royalty amounts based on sales
- `distribute-royalties`: Automatically distribute payments to authors
- `get-author-earnings`: View total earnings for an author

### 3. Sales Tracker (`sales-tracker.clar`)
Records book sales, tracks revenue, and provides transparent reporting.

**Key Functions:**
- `record-sale`: Log a book sale transaction
- `get-sales-data`: Retrieve sales statistics for a book
- `get-revenue-report`: Generate revenue reports for publishers/authors
- `update-pricing`: Modify book pricing

### 4. Collaboration Hub (`collaboration-hub.clar`)
Facilitates multi-author collaboration and contribution tracking.

**Key Functions:**
- `create-collaboration`: Start a new collaborative project
- `add-contributor`: Add authors/editors to a project
- `track-contribution`: Record individual contributions
- `finalize-collaboration`: Complete collaborative work and set final credits

### 5. Publishing Registry (`publishing-registry.clar`)
Central registry for published works, metadata, and licensing information.

**Key Functions:**
- `register-publication`: Add a new published work to the registry
- `update-metadata`: Modify book information and metadata
- `set-licensing-terms`: Define usage rights and licensing
- `verify-publication`: Confirm authenticity of published works

## Data Structures

### Manuscript
```clarity
{
  id: uint,
  title: (string-ascii 100),
  author: principal,
  content-hash: (buff 32),
  status: (string-ascii 20),
  editor: (optional principal),
  submission-date: uint,
  publication-date: (optional uint)
}
