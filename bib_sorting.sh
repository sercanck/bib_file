#!/bin/bash

sort_keys=False     #true: Sort key of entries in alphabetic order. Output: input_sorted.bib 
check_keys=False    #true: List duplicated keys
check_entries=False #true: List duplicated titles and doi numbers 

fn_input="${1//.bib}"    #input filename
fn_log=$fn_input"_log"
fn_output=$fn_input"_sorted.bib"

echo "Input file is $fn_input.bib"
echo "Output file is $fn_output"
echo "Log file is $fn_log"


while [[ $# -gt 1 ]]; do
    case "$2" in
        -s|--sort)
            sort_keys=True
            echo "Sort key of entries in alphabetic order. Output: $fn_output."
            shift 1
            ;;
        -k|--keys)
            check_keys=True
            echo "List duplicated keys."
            shift 1
            ;;
        -e|--entries)
            check_entries=True
            echo "List duplicated titles and doi numbers."
            shift 1
            ;;
         *)
            echo "Invalid option: $2"
            exit 1
            ;;   
    esac
done
echo "#####################################"


if [ "$sort_keys" = True ]; then
  fn_check=$fn_output
else
  fn_check=$fn_input".bib"
fi

if [ -f $fn_log ]; then
  rm $fn_log
fi

key_list=()
while IFS=" " read -r line; do #First read all keys and then sort them;
#     echo $line
     if [ "${line:0:1}" = "@" ]; then
        key_list+=("${line#*"{"}")        
     fi
done < $fn_input".bib"  


if [ "$sort_keys" = True ]; then
  fn_temp=$fn_input"_temp.bib"
  cp $fn_input".bib" $fn_temp
  echo "Sorting is started!"

  if [ -f $fn_output ]; then
     rm $fn_output
  fi
  
  IFS=$'\n' keys_sorted=($(sort <<<"${key_list[*]}")); unset IFS
    
  for key in "${keys_sorted[@]}"; do 
#    echo "key is "$key
    fentry=" "   
    while IFS=" " read -r line; do
#      line_nospace="$(echo -e "$line" | sed -e 's/^[[:space:]]*//')" #remove leading whitespace    

      if [[ "${line:0:1}" == "@" ]] && [[ "${line#*"{"}" == $key ]]; then #if the key matches in temp file
        fentry=$line  
      fi
      if [[ $fentry != " " ]]; then
         if [ "${line:0:1}" = "@" ]; then
           printf '%s\n' "$line" >> $fn_output  #write all fields to the output file 
         elif [ "$line" = "}" ]; then
            printf '%s\n' "$line" >> $fn_output  #write all fields to the output file 
            printf "\n" >> $fn_output
            sed "0,/$fentry/{s///}" -i $fn_temp #remove key from fn_temp for the sake of repeated keys
            break
         elif [ "${line: -2}" = "}}" ]; then
            printf '  %s,\n' "${line:0:-1}" >> $fn_output  #write all fields to the output file 
            printf "}\n\n" >> $fn_output
            sed "0,/$fentry/{s///}" -i $fn_temp #remove key from fn_temp for the sake of repeated keys
            break         
         elif [ "${line:0:5}" = "month"  ]; then #remove " marks from month field
           line="${line//\"}"
           printf '  %s\n' "$line" >> $fn_output                     
         else
           printf '  %s\n' "$line" >> $fn_output
         fi
      fi
    done < "$fn_temp" 
  done 

  rm $fn_temp
fi



#Print duplicated keys in key_list
if [ $check_keys = True ];  then
  IFS=$'\n' keys_duplicate=($(sort <<<"${key_list[*]}" | uniq -d -i)); unset IFS
  echo "###########################"
  echo "Duplicated entries in "$fn_input".bib :"
  printf "###########################\n" >> $fn_log
  printf "Duplicated entries:\n" >> $fn_log
  for key in "${keys_duplicate[@]}"; do
     echo $key
     printf '%s\n' "$key" >> $fn_log
  done
fi


if [ $check_entries = True ]; then
  echo "##########################"
  echo "Duplicated titles in "$fn_check" :"
  printf "###########################\n" >> $fn_log
  printf "Duplicated titles:\n" >> $fn_log

  title_list=()
#First look for the name
  while IFS=" " read -r line_nospace; do 
#      line_nospace="$(echo -e "$line" | sed -e 's/^[[:space:]]*//')" #remove leading whitespace

      if [[ ${line_nospace:0:5} = "title" ]]; then #if field is "title" 
#        title_raw="$(echo -e "$line_nospace" | sed -e 's/*=.//')" #remove leading
        title_raw=${line_nospace#*\{} # after "{"  
        title_raw="$(echo -e "$title_raw" | sed -e 's/^[[:space:]]*//')" #remove leading        
#        title_raw="${title_raw//'{'}"      # Remove {
        title_raw="${title_raw//'}'}"      # Remove }
        title_raw="${title_raw//','}"      # Remove ,
        title_raw="${title_raw//\"}"       # Remove "
        title_raw="${title_raw//' '/'_'}"  # Replace space with _
        
        title_list+=("$title_raw")
      fi
  done < $fn_check

  IFS=$'\n' titles_duplicate=($(sort <<<"${title_list[*]}" | uniq -d -i)); unset IFS
  for title in "${titles_duplicate[@]}"; do
     echo $title
     printf '%s\n' "$title" >> $fn_log
  done

  echo "##########################"
  echo "Duplicated doi in "$fn_check" :"
  printf "###########################\n" >> $fn_log
  printf "Duplicated doi:\n" >> $fn_log

  doi_list=()
#First look for the name
  while IFS=" " read -r line_nospace; do 
#      line_nospace="$(echo -e "$line" | sed -e 's/^[[:space:]]*//')" #remove leading whitespace

      if [[ ${line_nospace:0:3} = "doi" ]]; then #eger title alanı ise
#        title_raw="$(echo -e "$line_nospace" | sed -e 's/*=.//')" #remove leading
        doi_raw=${line_nospace#*\{} # after "{"  
        doi_raw="$(echo -e "$doi_raw" | sed -e 's/^[[:space:]]*//')" #remove leading        
#        doi_raw="$(echo -e "$doi_raw" | sed -e "s/{//")" # Remove { 
        doi_raw="${doi_raw//'}'}"      # Remove }
        doi_raw="${doi_raw//','}"      # Remove ,
        doi_raw="${doi_raw//\"}"       # Remove "                
        doi_raw="${doi_raw//' '/'_'}"  # Replace space with _        
        doi_list+=("$doi_raw")
      fi
  done < $fn_check

  IFS=$'\n' doi_duplicate=($(sort <<<"${doi_list[*]}" | uniq -d -i)); unset IFS
  for doi in "${doi_duplicate[@]}"; do
     echo $doi
     printf '%s\n' "$doi" >> $fn_log     
  done
 
fi
#################03/02/2025 - Sercan Cikintoglu#############
