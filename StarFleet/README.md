# StarFleet Academy - Cadet Training & Mentorship Protocol

A comprehensive smart contract for managing military-style training programs, cadet assignments, and instructor oversight on the Stacks blockchain.

## ✨ Features

### Core Capabilities
- **Training Program Management** - Instructors can launch programs with supervisor oversight
- **Cadet Assignment** - Distribute rank points (1-100) across specialized cadets
- **Specialty Tracking** - Five military specializations with validation
- **Session Recording** - Track training activities and durations
- **Graduation System** - Complete and seal training programs
- **Supervisor Controls** - Secondary authority for program oversight

### Security Features
- ✅ Self-assignment prevention (instructors can't be their own supervisors/cadets)
- ✅ Double-program prevention (one program per instructor)
- ✅ Rank validation (1-100 range enforcement)
- ✅ Specialty validation (only approved types)
- ✅ Sealed program protection (no modifications after graduation)
- ✅ Total rank overflow prevention

## 🏗 Architecture

### Data Flow
```
Instructor → Launch Program → Assign Cadets → Record Sessions → Graduate
              ↓                    ↓                ↓              ↓
         [Supervisor]        [Rank Points]    [Training Log]  [Sealed]
```

### Three-Tier Storage System

1. **Training Programs** - Main entity tracking program status
2. **Cadet Assignments** - Individual cadet allocations and specialties
3. **Instructor Status** - Activity logs and session durations

## 📖 Usage Guide

### Step 1: Launch a Training Program

Every instructor must first establish a training program with a designated supervisor.

```clarity
;; Launch program with supervisor oversight
(contract-call? .starfleet-academy launch-program 'SP2SUPERVISOR_ADDRESS)
```

**Requirements:**
- Supervisor address must be different from instructor
- Instructor can only have one active program

### Step 2: Assign Cadets

Distribute rank points to cadets with specific specialties.

```clarity
;; Assign cadet with 50 rank points in TACTICAL specialty
(contract-call? .starfleet-academy assign-cadet
    'SP2CADET_ADDRESS
    u50
    "TACTICAL"
    (some u"Specializing in combat maneuvers and defensive strategies"))
```

**Parameters:**
- `cadet` - Principal address of the cadet
- `rank` - Rank points between 1-100
- `specialty` - One of: ENGINEERING, MEDICAL, TACTICAL, SCIENCE, COMMAND
- `log` - Optional mission log (max 256 UTF-8 characters)

**Validation:**
- Cadet cannot be the instructor
- Total rank across all cadets cannot exceed 100
- Specialty must be from approved list
- Program must not be sealed

### Step 3: Record Training Sessions

Track instructor activity and training duration.

```clarity
;; Record training session with custom duration
(contract-call? .starfleet-academy training-session (some u5184000))

;; Or use default minimum duration
(contract-call? .starfleet-academy training-session none)
```

### Step 4: Graduate the Program

Supervisors can seal programs once training is complete.

```clarity
;; Supervisor graduates the program
(contract-call? .starfleet-academy graduate-program 'SP2INSTRUCTOR_ADDRESS)
```

**Requirements:**
- Must be called by the designated supervisor
- Program must not already be sealed
- Permanently locks the program from further modifications

## 📚 Function Reference

### Public Functions

#### `launch-program`
```clarity
(define-public (launch-program (supervisor principal)) ...)
```
**Purpose:** Initialize a new training program  
**Caller:** Instructor  
**Returns:** `(ok true)` or error  
**Errors:** ERR-INVALID-SUPERVISOR, ERR-PROGRAM-EXISTS

---

#### `assign-cadet`
```clarity
(define-public (assign-cadet 
    (cadet principal) 
    (rank uint) 
    (specialty (string-ascii 11)) 
    (log (optional (string-utf8 256)))) ...)
```
**Purpose:** Designate a cadet with rank and specialty  
**Caller:** Instructor  
**Returns:** `(ok true)` or error  
**Errors:** ERR-INVALID-CADET, ERR-TRAINING-SEALED, ERR-INVALID-SPECIALTY, ERR-INVALID-RANK

---

#### `training-session`
```clarity
(define-public (training-session (duration (optional uint))) ...)
```
**Purpose:** Record instructor training activity  
**Caller:** Instructor  
**Returns:** `(ok true)`  
**Notes:** Uses default minimum if duration not provided

---

#### `graduate-program`
```clarity
(define-public (graduate-program (instructor principal)) ...)
```
**Purpose:** Complete and seal a training program  
**Caller:** Supervisor  
**Returns:** `(ok true)` or error  
**Errors:** ERR-NOT-INSTRUCTOR, ERR-PROGRAM-NOT-FOUND, ERR-TRAINING-SEALED

---

### Read-Only Functions

#### `get-program`
```clarity
(define-read-only (get-program (instructor principal)) ...)
```
**Returns:** Optional program data or none

---

#### `get-cadet`
```clarity
(define-read-only (get-cadet (instructor principal) (cadet principal)) ...)
```
**Returns:** Optional cadet assignment data or none

---

#### `is-program-active`
```clarity
(define-read-only (is-program-active (instructor principal)) ...)
```
**Returns:** Boolean indicating if program is active and not sealed

## 🗂 Data Structures

### Training Programs Map
```clarity
(define-map training-programs principal {
    active: bool,              ;; Program operational status
    supervisor: principal,      ;; Oversight authority
    last-update: uint,         ;; Last modification block height
    sealed: bool,              ;; Graduation completion flag
    total-rank: uint           ;; Sum of all assigned rank points
})
```

### Cadet Assignments Map
```clarity
(define-map cadet-assignments 
    { instructor: principal, cadet: principal }
    {
        rank-points: uint,                    ;; Individual rank allocation
        specialty: (string-ascii 11),         ;; Military specialty
        mission-log: (optional (string-utf8 256))  ;; Training notes
    }
)
```

### Instructor Status Map
```clarity
(define-map instructor-status principal {
    last-training-session: uint,  ;; Last activity block height
    session-duration: uint        ;; Training period length
})
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u200 | ERR-NOT-INSTRUCTOR | Caller is not authorized |
| u201 | ERR-PROGRAM-EXISTS | Instructor already has a program |
| u202 | ERR-PROGRAM-NOT-FOUND | No program found for instructor |
| u203 | ERR-INVALID-CADET | Invalid cadet address (self-assignment) |
| u204 | ERR-TRAINING-SEALED | Program is graduated and locked |
| u205 | ERR-INVALID-SUPERVISOR | Invalid supervisor address |
| u206 | ERR-INVALID-SPECIALTY | Specialty not in approved list |
| u207 | ERR-INVALID-RANK | Rank outside valid range or total exceeded |

## 🔒 Security

### Protection Mechanisms

1. **Self-Assignment Prevention**
   - Instructors cannot be their own supervisors
   - Instructors cannot assign themselves as cadets

2. **State Protection**
   - Sealed programs cannot be modified
   - Only supervisors can graduate programs
   - Only instructors can assign cadets to their own programs

3. **Input Validation**
   - Rank points validated (1-100 range)
   - Specialties checked against whitelist
   - Total rank overflow prevention
   - Automatic sanitization of invalid inputs

4. **Data Integrity**
   - Block height tracking for audit trails
   - Immutable graduation records
   - Update tracking on all modifications
