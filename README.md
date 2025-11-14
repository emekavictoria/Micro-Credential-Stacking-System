# Micro-Credential Stacking System

A robust Clarity smart contract for issuing, managing, and stacking micro-credentials on the Stacks blockchain. This system enables educational institutions, organizations, and authorized issuers to create verifiable digital credentials that users can collect and organize into meaningful credential stacks.

## Overview

The Micro-Credential Stacking System provides a decentralized framework for:
- **Creating** verifiable credentials with point values
- **Issuing** credentials to users with expiration dates
- **Stacking** multiple credentials to demonstrate comprehensive skill sets
- **Tracking** user progress through accumulated points
- **Verifying** credential authenticity and validity

## Key Features

### 1. Authorization Management
- Contract owner can authorize credential issuers
- Role-based access control for credential creation
- Secure issuer verification system

### 2. Credential Management
- Create credentials with custom names, categories, and point values
- Track credential issuer and creation timestamp
- Deactivate outdated or invalid credentials
- Automatic validation of all inputs

### 3. User Credential Issuance
- Issue credentials to specific users
- Set expiration dates for time-sensitive credentials
- Attach metadata for additional context
- Automatic point accumulation for users
- Built-in verification tracking

### 4. Credential Stacking
- Create collections of up to 20 credentials
- Automatic calculation of total stack points
- Verify stack completion before marking as complete
- Track stack ownership and creation date

### 5. Validation & Security
- Comprehensive input validation on all functions
- Expiration checking for credentials
- Ownership verification for protected operations
- Zero compiler warnings - production-ready code

## Contract Functions

### Authorization Functions

#### `add-issuer`
```clarity
(add-issuer (issuer principal))
```
Authorizes a principal to issue credentials. Only contract owner can call.

#### `remove-issuer`
```clarity
(remove-issuer (issuer principal))
```
Revokes issuer authorization. Only contract owner can call.

#### `is-authorized-issuer`
```clarity
(is-authorized-issuer (issuer principal))
```
Read-only function to check if a principal is an authorized issuer.

### Credential Management

#### `create-credential`
```clarity
(create-credential (name (string-ascii 50)) (category (string-ascii 30)) (points uint))
```
Creates a new credential type. Only authorized issuers or contract owner can call.
- **name**: Credential name (max 50 characters)
- **category**: Credential category (max 30 characters)
- **points**: Point value (must be > 0)
- **Returns**: Credential ID

#### `deactivate-credential`
```clarity
(deactivate-credential (credential-id uint))
```
Deactivates a credential. Only the original issuer can call.

#### `issue-credential`
```clarity
(issue-credential (user principal) (credential-id uint) (expires-at uint) (metadata (string-ascii 100)))
```
Issues a credential to a specific user. Only the credential's issuer can call.
- **user**: Recipient principal
- **credential-id**: ID of credential to issue
- **expires-at**: Block height when credential expires
- **metadata**: Additional information (max 100 characters)

### Verification Functions

#### `verify-user-credential`
```clarity
(verify-user-credential (user principal) (credential-id uint))
```
Verifies if a user has a valid (non-expired) credential.

### Stack Management

#### `create-stack`
```clarity
(create-stack (name (string-ascii 50)) (credential-ids (list 20 uint)))
```
Creates a credential stack. Any user can call.
- **name**: Stack name (max 50 characters)
- **credential-ids**: List of credential IDs (max 20)
- **Returns**: Stack ID

#### `check-stack-completion`
```clarity
(check-stack-completion (user principal) (stack-id uint))
```
Checks if a user has earned all credentials in a stack.

#### `complete-stack`
```clarity
(complete-stack (stack-id uint))
```
Marks a stack as completed. Only stack owner can call after earning all credentials.

### Read-Only Functions

#### `get-credential`
```clarity
(get-credential (credential-id uint))
```
Retrieves credential details.

#### `get-user-credential`
```clarity
(get-user-credential (user principal) (credential-id uint))
```
Retrieves a user's specific credential information.

#### `get-stack`
```clarity
(get-stack (stack-id uint))
```
Retrieves stack details.

#### `get-user-points`
```clarity
(get-user-points (user principal))
```
Returns total points accumulated by a user.

#### `get-credential-count`
```clarity
(get-credential-count)
```
Returns total number of credentials created.

#### `get-stack-count`
```clarity
(get-stack-count)
```
Returns total number of stacks created.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation requires contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-unauthorized` | Unauthorized operation |
| u104 | `err-invalid-credential` | Invalid credential data |
| u105 | `err-expired` | Credential has expired |
| u106 | `err-not-issuer` | Caller is not the issuer |
| u107 | `err-invalid-stack` | Invalid stack configuration |
| u108 | `err-invalid-input` | Invalid input parameters |

## Usage Examples

### Example 1: Setting Up Issuers
```clarity
;; Contract owner authorizes a university
(contract-call? .micro-credentials add-issuer 'SP2UNIVERSITY...)

;; Check authorization
(contract-call? .micro-credentials is-issuer-authorized 'SP2UNIVERSITY...)
```

### Example 2: Creating and Issuing Credentials
```clarity
;; University creates a credential
(contract-call? .micro-credentials create-credential 
    "Blockchain Basics" 
    "Technology" 
    u100)

;; Issue credential to student (expires in 52,560 blocks ≈ 1 year)
(contract-call? .micro-credentials issue-credential 
    'SP2STUDENT... 
    u1 
    (+ block-height u52560)
    "Completed with distinction")
```

### Example 3: Creating and Completing Stacks
```clarity
;; Student creates a learning path stack
(contract-call? .micro-credentials create-stack 
    "Full Stack Developer Path"
    (list u1 u2 u3 u4 u5))

;; Check completion status
(contract-call? .micro-credentials check-stack-completion 
    'SP2STUDENT... 
    u1)

;; Mark stack as completed
(contract-call? .micro-credentials complete-stack u1)
```

## Security Features

- **Input Validation**: All user inputs are validated before processing
- **Access Control**: Role-based permissions for sensitive operations
- **Expiration Checking**: Automatic validation of credential validity
- **Ownership Verification**: Ensures only authorized users can modify resources
- **No Unchecked Data**: Zero compiler warnings - all data flows are validated

## Use Cases

1. **Educational Institutions**: Issue academic credentials and certificates
2. **Professional Training**: Track skill development and certifications
3. **Corporate Learning**: Manage employee training and development
4. **Online Courses**: Provide verifiable completion certificates
5. **Skill Portfolios**: Build comprehensive skill documentation
6. **Career Pathways**: Define and track career progression routes

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract deployer becomes the owner
3. Owner authorizes issuers using `add-issuer`
4. Issuers create credentials using `create-credential`
5. Issuers issue credentials to users
6. Users create and complete stacks

## Best Practices

- Set realistic expiration dates for credentials (typically 1-5 years)
- Use descriptive names and categories for easy identification
- Include relevant metadata when issuing credentials
- Regularly review and deactivate outdated credentials
- Create meaningful stacks that represent coherent skill sets
- Verify stack completion before marking as complete

## Future Enhancements

Potential improvements for future versions:
- Credential transfer/revocation mechanisms
- Stack templates and recommendations
- Achievement badges and milestones
- Integration with external verification systems
- Weighted credential stacks
- Time-based point decay for outdated skills
