#!/bin/bash
# publish-to-github.command
# Double-click this file to create & push the roblox-zune-runtime repo to GitHub.

set -e
cd "$(dirname "$0")"

echo "=== roblox-zune-runtime: publishing to GitHub ==="
echo ""

# Remove stale git lock file if present
if [ -f .git/index.lock ]; then
  echo "Removing stale git lock file..."
  rm -f .git/index.lock
fi

# Configure git identity if not already set
git config user.name  "$(git config --global user.name  2>/dev/null || echo 'Reikan404')"
git config user.email "$(git config --global user.email 2>/dev/null || echo 'brvvvvjsgb@privaterelay.appleid.com')"

# Stage and commit everything
echo "Staging files..."
git add .
echo "Creating initial commit..."
git commit -m "Initial commit: phases 0–3 complete (Signal, Instance, DataTypes, Enums)" || echo "(nothing to commit, skipping)"

# Create public GitHub repo and push
echo ""
echo "Creating public GitHub repo 'roblox-zune-runtime'..."
gh repo create roblox-zune-runtime \
  --public \
  --description "Headless Roblox runtime mock in Luau, for the Zune test runner" \
  --source=. \
  --remote=origin \
  --push

echo ""
echo "✅ Done! Your repo is live at: https://github.com/$(gh api user --jq .login)/roblox-zune-runtime"
echo ""
read -p "Press Enter to close this window..."
