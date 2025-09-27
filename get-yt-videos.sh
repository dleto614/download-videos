#!/usr/bin/env bash

# Used this command for reference: yt-dlp -j --flat-playlist ytsearch10:"cats" | jq -r .original_url | sort -u
# This is documenation now.

# TODO: Integrat the shell script to search rumble and feed the urls into yt-dlp.
# TODO: Integrate downloading a single video that is given (make a function that is used by the first TODO).
# TODO: Read from a file a list of urls to download.
# TODO: Integrate proxies to rotate.

SEARCH_TERM=""
NUM_RESULTS=""

DOWNLOAD_DIR="."
SUBTITLE_FOLDER=""
JSON_FILE=""

DOWNLOAD_SUBTITLES=false


usage() {
  echo "Usage: "$0" [ -s SEARCH_TERM ]
  [ -j JSON FILE ] 
  [ -n NUM_RESULTS ]
  [ -d DIRECTORY TO SAVE VIDEOS IN ]
  [ -t SUBTITLE FOLDER ]
  [ -S DOWNLOAD SUBTITLES ]
  [ -h HELP ]" 1>&2
}

exit_error() {
  usage
  echo "---------------"
  echo "Exiting!"
  exit 1
}

get_videos() {
  local results=$(yt-dlp -j --flat-playlist ytsearch"$NUM_RESULTS":"$SEARCH_TERM")
  echo "$results"
}

download_videos() {
  local chunk_size=10
  local -a buffer=()
  local count=0
  local line

  while IFS= read -r line
  do
    [[ -z "$line" ]] && continue  # Skip empty lines
    buffer+=("$line")
    ((count++))

    if (( count == chunk_size ))
    then
      process_chunk "${buffer[@]}"
      buffer=()
      count=0
    fi
  done <<< "$1"

  # Process remaining lines
  if (( count > 0 ))
  then
    process_chunk "${buffer[@]}"
  fi

  if [[ -n "$SUBTITLE_FOLDER" ]]
  then
    mkdir -p "$DOWNLOAD_DIR"/"$SUBTITLE_FOLDER"
    find "$DOWNLOAD_DIR" -maxdepth 1 -type f -name '*.srt' -execdir mv {} "$SUBTITLE_FOLDER"/ \;
  fi

  echo "[*] Done downloading all videos..."
}

process_chunk() {
  local urls=("$@")
  echo "Starting chunk of ${#urls[@]} downloads..."
  for url in "${urls[@]}"
  do
    echo "Downloading: $url"
    while true
    do
      sleep $((RANDOM % 7 + 5))
      if [ "$DOWNLOAD_SUBTITLES" == true ]
      then
        yt-dlp -t mp4 --limit-rate 1M --sleep-requests 1 --max-sleep-interval 30 --sleep-interval 5 --no-overwrites --add-header "Referer: https://www.youtube.com/" --add-header "Accept-Language: en-US,en;q=0.9" --add-header "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36" --write-sub --sub-format "srt" -P "$DOWNLOAD_DIR" "$url"
      else
        yt-dlp -t mp4 --limit-rate 1M --sleep-requests 1 --max-sleep-interval 30 --sleep-interval 5 --no-overwrites --add-header "Referer: https://www.youtube.com/" --add-header "Accept-Language: en-US,en;q=0.9" --add-header "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36" -P "$DOWNLOAD_DIR" "$url"
      fi
    done
  done
}


while getopts "s:j:d:t:n:hS" opt
do
  case ${opt} in
    s)
      SEARCH_TERM="${OPTARG}"
      ;;
    j)
      JSON_FILE="${OPTARG}"
      ;;
    n)
      NUM_RESULTS="${OPTARG}"
      ;;
    d)
      DOWNLOAD_DIR="${OPTARG}"
      ;;
    t)
      SUBTITLE_FOLDER="${OPTARG}"
      ;;
    S)
      DOWNLOAD_SUBTITLES=true
      ;;
    h)
      exit_error
      ;;
  esac
done

if [[ -z "$SEARCH_TERM" || -z "$NUM_RESULTS" ]]
then
  echo "[!] Error: Not all required arguments were inputted"
  exit_error
  exit 1
fi

if [[ -n "$DOWNLOAD_DIR" ]]
then
  mkdir -p "$DOWNLOAD_DIR"
fi

if [[ ! -w "$DOWNLOAD_DIR" ]]
then
  echo "[!] Error: Cannot write to download directory: $DOWNLOAD_DIR"
  usage
  exit 1
fi

results=$(get_videos "$SEARCH_TERM" "$NUM_RESULTS")

if [[ -n "$JSON_FILE" ]]
then
  echo "$results" > "$JSON_FILE" # Save results to JSON OUTPUT FILE
fi

# Search and display the results
urls=$(echo "$results" | jq -r 'select(.original_url != null) | .original_url')
download_videos "${urls[@]}"
