#!/usr/bin/env bash
# Fetches the free MakeHuman assets the prototype pipeline was built with.
# The base mesh comes from the official MakeHuman repository (CC0).
# Morph targets, skins and clothes come from the makehuman-data npm mirror (2016), which still
# carries the old license labels. MakeHuman relicensed its base mesh and system assets as CC0 in 2020;
# for the shipping game, replace these with the official CC0 asset packs:
#   https://static.makehumancommunity.org/assets/assetpacks.html
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p assets; cd assets
curl -fsSL -o base.obj https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/3dobjs/base.obj
npm pack makehuman-data@0.0.2 >/dev/null
mkdir -p makehuman-data && tar xzf makehuman-data-0.0.2.tgz -C makehuman-data && rm makehuman-data-0.0.2.tgz
echo "assets ready in $(pwd)"
