#!/bin/bash

# Check for system updates using yay
update_count=$(yay -Qu | wc -l)

if [[ $update_count -gt 0 ]]; then
  echo "System updates available ($update_count packages)"
  exit 0
else
  echo "System is up to date"
  exit 1
fi
