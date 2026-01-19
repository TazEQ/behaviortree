#!/bin/bash
set -e

VERSION="${1:-dev}"
OUTPUT_FILE="${2:-behaviortree.simba}"
BUILD_DATE=$(date -u +"%Y-%m-%d %H:%M:%S UTC")
VERSION_UNDERSCORE="${VERSION//./_}"

SOURCE_FILES=(
    "src/blackboard.simba"
    "src/types.simba"
    "src/tree.simba"
    "src/actions.simba"
    "src/composites.simba"
    "src/decorators.simba"
    "src/reactive.simba"
    "src/utilities.simba"
    "src/features.simba"
)

process_file() {
    local file="$1"
    local in_ifndef_block=0

    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ ^\{.*DEFINE\ WL_.*_INCLUDED\} ]]; then
            continue
        fi
        if [[ "$line" =~ ^\{.*SCOPEDENUMS\ ON\} ]]; then
            continue
        fi
        if [[ "$line" =~ ^\{.*IFNDEF\ WL_(BEHAVIORTREE|BLACKBOARD|THREADING).*\} ]]; then
            in_ifndef_block=1
            continue
        fi
        if [[ $in_ifndef_block -eq 1 ]] && [[ "$line" =~ ^\{.*ENDIF\} ]]; then
            in_ifndef_block=0
            continue
        fi
        if [[ $in_ifndef_block -eq 1 ]]; then
            continue
        fi
        echo "$line"
    done < "$file"
}

cat > "$OUTPUT_FILE" << HEADER
(*
BehaviorTree $VERSION - Amalgamated Distribution
Build: $BUILD_DATE
https://github.com/WaspScripts/behaviortree
Credits: TazE
*)

{\$DEFINE WL_BEHAVIORTREE_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_TYPES_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_TREE_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_ACTIONS_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_COMPOSITES_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_DECORATORS_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_REACTIVE_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_UTILITIES_INCLUDED}
{\$DEFINE WL_BEHAVIORTREE_FEATURES_INCLUDED}
{\$DEFINE WL_BLACKBOARD_INCLUDED}

{\$IFNDEF WL_THREADING_INCLUDED}
  {\$INCLUDE_ONCE WaspLib/utils/threading.simba}
{\$ENDIF}

{\$SCOPEDENUMS ON}

HEADER

sed -i 's/{\\$/{$/g' "$OUTPUT_FILE"

for file in "${SOURCE_FILES[@]}"; do
    if [[ -f "$file" ]]; then
        echo "Processing: $file"
        section_name=$(basename "$file" .simba | tr '[:lower:]' '[:upper:]')
        echo "" >> "$OUTPUT_FILE"
        echo "(* $section_name *)" >> "$OUTPUT_FILE"
        echo "" >> "$OUTPUT_FILE"
        process_file "$file" >> "$OUTPUT_FILE"
    else
        echo "File not found: $file"
        exit 1
    fi
done

echo "Done: $OUTPUT_FILE ($(wc -l < "$OUTPUT_FILE") lines)"
