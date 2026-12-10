#!/usr/bin/env bash
# ==============================================================================
# SMART KJA - GitHub Upload Automation Script (Mode SSH)
# Pengembang: Nabil Ali Naufal (github.com/nabilanaufal12)
# ==============================================================================

set -e

REPO_SSH="git@github.com:nabilanaufal12/smart_kja.git"
PROJECT_DIR="/home/mizuuu/develop/smart_kja"

echo "🌊 Menyiapkan upload SMART KJA ke GitHub via SSH..."
cd "$PROJECT_DIR"

# 1. Pastikan branch utama bernama main
git branch -M main 2>/dev/null || true

# 2. Atur remote origin ke SSH
echo "🔗 Mengubah remote origin ke SSH: $REPO_SSH..."
git remote remove origin 2>/dev/null || true
git remote add origin "$REPO_SSH"

# 3. Push langsung via SSH (tanpa perlu input username & password)
echo "🚀 Mengunggah ke GitHub via SSH..."
git push -u origin main

echo "🎉 BERHASIL! Seluruh source code aplikasi SMART KJA sudah live di:"
echo "👉 https://github.com/nabilanaufal12/smart_kja"
