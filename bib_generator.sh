#sort bu kodun işi degil!!!! 
#duzenlenmis dosyadan uretmek mantıklı.

#TODO: if: bos satirsa atla

fn_input="$1"    #input filename
fn_output=$fn_input"_new.bib"

echo "Input file is $fn_input.bib"
echo "Output file is $fn_output"
echo "#####################################"
#############################################################

entry_field_list=( "author","year", "address", "booktitle", "chapter", "doi", "eid", "edition", "editor", "howpublished", "institution",\
                   "isbn", "issn", "journal", "key", "month", "note", "number", "organization", "pages", "publisher", "school",\
                   "series", "title", "type", "url", "volume", "adress", \
                   "adsurl", "archivePrefix", "eprint"  )
     
####################################################################
handle_duplicatedkeys () {
  local IFS=" "
  local count=$1
  local key=$2
  affix_list=( "a" "b" "c" "d" "e" "f" "g" "h" )
  local k=0
  while [ "$count" -gt "0" ]; do
    sed "0,/$key/{s/$key/${key%?}${affix_list[$k]}","/}" -i $fn_output
    ((count--))
    ((k++))
  done
}

write_block () {
  local block=$2
  local type="${1,,}"

#  get_fauthor "${block,,}"
  local fauthor=$(get_fauthor "${block,,}")
  local year=$(get_year "${block,,}")  
  if [ $type = "@book" ]; then
    local fline=$type"{book_"$fauthor${year:2:2}","
  else
    local fline=$type"{"$fauthor${year:2:2}","  
  fi
  printf '%s\n' "$fline" >> $fn_output
  local IFS="%"
  for fields in $2; do

    islastline=$(check_field ${fields,,} "}")

    if [ $islastline = "False" ]; then

      isabstract=$(check_field ${fields,,} "abstract")
      iskeywords=$(check_field ${fields,,} "keywords")
      if [ $isabstract = "True" ] || [ $iskeywords = "True" ]; then #remove keywords and abstract fields
        continue
      fi

      ismonth=$(check_field ${fields,,} "month")
      if [ $ismonth = "True"  ]; then #remove " marks from month field
           fields="${fields//\"}"
      fi
    
      is_dbraces=$(check_lastchar $fields "}}")
      if [ $is_dbraces = "True"  ]; then #replace }} with }
           fields="${fields//'}}'/'}'}"
           islastline=True
      fi

      printf '  %s\n' "$fields" >> $fn_output

    fi
    
    if [ $islastline = "True" ]; then
      printf '}\n\n' "$fields" >> $fn_output                
    fi
            
  done
}

get_fauthor () {
  local IFS="%"
  for fields in $1; do
    if [ "${fields:0:6}" = "author" ]; then
      local line="${fields#*=}" #after =
      line="${line//'\k '}"
      line="${line//'\u '}"
      line="${line//'\c '}"      
      local IFS=' '','
      for text in $line; do
        if [[ $text == *"."* ]]; then
          continue
        else
          text="${text//'\k'}"
          text="${text//'\u'}"
          text="${text//'\c'}"
          text="${text//\\}"
          text="${text//\\}"
          text="${text//\"}"
          text="${text//\'}"
          text="${text//\{}"
          text="${text//\}}"
          text="${text//-}"
          text="${text//' '/}"
          echo $text
          exit
        fi
      done
      exit
    fi
  done
}

get_year () {
  local IFS="%"
  for fields in $1; do
    if [ "${fields:0:4}" = "year" ]; then
      local text="${fields#*=}" #after =
      text="${text//,}"        #before first ,
      text="${text//'\k'}"
      text="${text//'\u'}"
      text="${text//'\c'}"
      text="${text//\\}"
      text="${text//\\}"
      text="${text//\"}"
      text="${text//\'}"
      text="${text//\{}"
      text="${text//\}}"
      text="${text//-}"
      text="${text//' '/}"

      echo "$text" 
      exit 
    fi
  done
}

check_field () {
  local field_name=$1
  field_name="${field_name%%=*}"
  if [ $2 = "${field_name//' '/}" ]; then
    echo "True"
  else
    echo "False"
  fi
}

check_lastchar () {
  local field_name=$1
  length=${#2}
  offset=-1*length
  if [ "${field_name: $offset}" = "$2" ]; then
    echo "True"
  else
    echo "False"
  fi
}

#####################################################################
if [ -f $fn_output ]; then
   rm $fn_output
fi  

while IFS=$'\t'" " read -r line; do 
#    line="${line//'^I'/}"    #"$(echo -e "$line" | tr -cd '[:print:]')"
    if [ "${line:0:1}" = "@" ]; then
       new_block=True
       type="${line%%\{*}"
       block=""
       continue       
    fi   
    
    if [ $new_block = True ]; then
      block=$block$line"%"
    fi
    
    if [[ "${line: -2}" == "}}" ]] || [[ "$line" == "}"  ]]; then
      new_block=False 
      write_block $type "$block"
    fi   
done < "$fn_input"".bib"     

key_list=()
while IFS=" " read -r line; do #First read all keys and then sort them;
     if [ "${line:0:1}" = "@" ]; then
        key_list+=("${line#*"{"}")        
     fi
done < $fn_output  

IFS=$'\n' keys_duplicate=($(sort <<<"${key_list[*]}" | uniq -d -i -c)); unset IFS
for key in "${keys_duplicate[@]}"; do
     handle_duplicatedkeys $key
done

#############10/02/2025 - Sercan Cikintoglu######################
