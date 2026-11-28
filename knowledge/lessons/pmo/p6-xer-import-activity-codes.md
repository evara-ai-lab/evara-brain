---
engineer: isllmamr
department: pmo
area: Primavera P6
date: 2026-11-28
---

## Problem
Activity codes are lost when importing an XER file from another office.

## What failed
Importing with the default "Update existing project" option.

## What worked
Import as a new project first, then copy the activity codes from the global codes list.

## How it was checked
Compared activity counts and codes before and after import on a test schedule with 120 activities.
