#!/bin/bash

#The script will first check if the user is root and has "admin privaledges"
root_check(){
    if [[ ! $(id -u) == "0" ]];
        then
            echo "The tool must run as root."
            exit 1
    fi
}

#the script will check if the required tools for the script are installed
tools_check(){
    command -v nmap &> /dev/null
	if [[ $? = "0" ]];
		then
			echo "nmap is installed" >> "$or/report.txt"
		else
			echo "nmap is not installed, Now installing nmap..." >> "$or/report.txt"
			(apt update ; apt install nmap -y) &> /dev/null
	fi
    command -v hydra &> /dev/null
	if [[ $? = "0" ]];
		then
			echo "hydra is installed" >> "$or/report.txt"
		else
			echo "hydra is not installed, Now installing hydra..." >> "$or/report.txt"
			(apt update ; apt install hydra -y) &> /dev/null
	fi
    command -v searchsploit &> /dev/null
	if [[ $? = "0" ]];
		then
			echo "searchsploit is installed" >> "$or/report.txt"
		else
			echo "searchsploit is not installed, Now installing searchsploit..." >> "$or/report.txt"
			(apt update ; apt install searchsploit -y) &> /dev/null
	fi
}

hello(){
    figlet "Welcome!"
}

#The script will create a report folder + timestamp of the start of the script
reporting(){
ts=$(date "+%H:%M")
ts2=$(date "+%I:%M %p")
start_time=$(date +%s)

read -p "Enter a name for the output directory [default is 'vulner']:" ud
if [[ -z $ud ]];
    then
        ud="vulner"
fi

mkdir -p ./$ud/{logs_$ts,reports_$ts} 2> /dev/null
echo "The tool will save output logs and reports at: $(pwd)/$ud"
or="$(pwd)/$ud/reports_$ts"
ol="$(pwd)/$ud/logs_$ts"
echo "The tool has started at: $ts2" >> "$or/report.txt"
}

#The script will ask the user to input a network IP address and make sure that its valid
valid_IP(){
    read -p "Please enter your target network IP address [ip/netmask-10.0.0.0/24]: " un
    ip="$(echo $un | cut -d "/" -f 1)"
    netmask="$(echo $un | cut -d "/" -f 2)"

    if [[ ! $ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]];
        then
            echo "your ip address is invalid"
            echo "Please try again"
            sleep 2
            valid_IP
    fi

    if [[ ! $netmask -lt 32 ]];
        then
            echo "Your netmask is invalid"
            echo "Please try again"
            sleep 2
            valid_IP
        else
            echo "Your target ip address to scan is: $ip in the network mask: $netmask" | tee -a "$or/report.txt"
    fi
    read -p "Please approve the network address to scan [y/n/exit]" ua
    
    if [[ $ua == "y" ]];
        then
            :
    elif [[ $ua == "n" ]];
        then
            echo "Start again and input the correct network ip address and netmask"
            sleep 2
            valid_IP
    elif [[ $ua == "exit" ]];
        then
            echo "The tool will exit in 3 seconds"
            for x in {1..3};do
                echo "$x..."
                sleep 1
            done
            exit 1
    fi
}

#The script will scan the network using the basic/full option
scanning(){
    echo "--------------------------------------------------"
    read -p "The tool has 2 scanning options: basic/full
    [basic] will scan your network to find TCP and UDP open ports with service version detection
    [full] will scan like basic but will add vulnerabilities detected on live hosts
    [+] Please choose your scanning option [basic/full]: " user_scan
    echo "The user chose scanning mode $user_scan" | tee -a "$or/report.txt"

    case $user_scan in
        "basic")
                echo "The tool will start the basic scan on the target: $un"
                #nmap -Pn -sV -p 21,22,23,3389 --exclude $ip,192.168.202.128 -T5 --open $un -oN "$ol/nmap_scan.txt" &> /dev/null
                nmap -Pn -sV -p- -sU -sT --exclude $ip,192.168.202.128 --open $un -oN "$ol/nmap_scan.txt" &> /dev/null
                awk '/Nmap scan report for/ {ip=$5} /Host is up/ {print "\n[" ++i "] Host: " ip} /^[0-9]+\/tcp[[:space:]]+open/ {print "    - Port: " $1 " (" $3 ")"}' "$ol/nmap_scan.txt" >> "$or/hosts.txt"
                echo "The targets with open ports:" >> "$or/report.txt"
                awk '/Nmap scan report for/ {ip=$5} /Host is up/ {print "\n[" ++i "] Host: " ip} /^[0-9]+\/tcp[[:space:]]+open/ {print "    - Port: " $1 " (" $3 ")"}' "$ol/nmap_scan.txt" >>"$or/report.txt"

        ;;
        "full")
                echo "The tool will start the full scan on the target: $un"
                #nmap -Pn -sV -p 21,22,23,3389 --script=vuln --exclude $ip,192.168.202.128 -T5 --open $un -oN "$ol/nmap_scan.txt" &> /dev/null
                nmap -Pn -sV -p- -sU -sT --script=vuln --exclude $ip,192.168.202.128 --open $un -oN "$ol/nmap_scan.txt" &> /dev/null
                awk '/Nmap scan report for/ {ip=$5} /Host is up/ {print "\n[" ++i "] Host: " ip} /^[0-9]+\/tcp[[:space:]]+open/ {print "    - Port: " $1 " (" $3 ")"}' "$ol/nmap_scan.txt" >> "$or/hosts.txt"
                echo "The targets with open ports:" >> "$or/report.txt"
                awk '/Nmap scan report for/ {ip=$5} /Host is up/ {print "\n[" ++i "] Host: " ip} /^[0-9]+\/tcp[[:space:]]+open/ {print "    - Port: " $1 " (" $3 ")"}' "$ol/nmap_scan.txt" >>"$or/report.txt"
        ;;
        *)
                echo "no input or valid scan option has been chosen"
                scanning
        ;;
    esac
}

#The tool will check for vulnerabilities if the user has chosen full scan
vulnerabilities(){
if [[ $user_scan = "full" ]];
    then
        echo "--------------------------------------------------"
        echo "The tool will attempt to find exploits for found vulnerabilities..."
        cve=$(grep -oP 'CVE-\K[0-9]{4}-[0-9]+' "$ol/nmap_scan.txt" | sort -u)
        for c in $cve ; do
            searchsploit --cve $c --exclude="/shellcodes/" 
        done | grep -vE "No Results|Exploit Title|---" | tee -a "$ol/exploits.txt"
        echo "--------------------------------------------------"
        echo "[+] The tool has found a total of $(wc -l < $ol/exploits.txt) exploits!"

fi
}

#The script will ask the user to select the host+service to brute force
service_bf(){
echo "--------------------------------------------------"
echo "The tool has found $(grep Host "$or/hosts.txt" | wc -l) active hosts" >> "$or/report.txt"
echo "The tool has found the following hosts:"
cat "$or/hosts.txt"
echo "--------------------------------------------------"
read -p "Please select which host would you like to brute force:" host_select
chosen_host=$(awk -v num="[$host_select]" '$1 == num {print $3}' "$or/hosts.txt")

if [[ -n "$chosen_host" ]];
    then
        echo "The user selected the host: $chosen_host" >> "$or/report.txt"
        echo -e "\nThe tool has found the following services:"
        echo "--------------------------------------------------"
        awk -v num="[$host_select]" '$1 == num {capture=1; next} /^\[/ {capture=0} capture {print}' "$or/hosts.txt" | grep -oP '\(\K[^)]+' | sed 's/^/[+] /'
        echo "--------------------------------------------------"
        read -p "Which service would you like to brute force? [Enter a single service]:" user_service

        if [[ "$user_service" == "ms-wbt-server" ]];
            then
                user_service="rdp"
        fi

        echo "The user selected the service: $user_service for brute force" >> "$or/report.txt"
        read -p "Your target service is: $user_service, please approve [y/n]:" ua2
        
        if [[ $ua2 == "y" ]];
            then
                :
        elif [[ $ua2 == "n" ]];
            then
                echo "Please select your service again.."
                sleep 2
                service_bf
        else
            echo "Your input is invalid, please try again..."
            sleep 2
            service_bf
        fi
    else
        echo "Your input is invalid, please try again..."
        sleep 2
        service_bf
fi
}

#The script will ask the user either to supply their own user/password list or use a built-in list
userlist(){
echo "--------------------------------------------------"
echo "The tool would like to start Brute forcing your target.
[+] Please enter your USERS file or press ENTER for built-in credentials:"
read users_file

if [[ -z "$users_file" ]];
	then
		users_file="/usr/share/wordlists/fasttrack.txt"
		echo "No file submitted. The tool will use the built-in list" | tee -a "$or/report.txt"
		echo "--------------------------------------------------"
	elif
		[[ ! -f "$users_file" ]];
	then	
		echo "The path you entered was not found. Please type in a valid path"
		userlist
	else
		echo "Great! The tool will use your custom user credentials file" | tee -a "$or/report.txt"
		echo "--------------------------------------------------"
fi
}
passlist(){
echo "[+] Please enter your PASSWORDS file or press ENTER for built-in credentials:"
read passwords_file

if [[ -z "$passwords_file" ]];
	then
		passwords_file="/usr/share/wordlists/fasttrack.txt"
		echo "No file submitted. The tool will use the built-in passwords credentials file" | tee -a "$or/report.txt"
		echo "--------------------------------------------------"
	elif
		[[ ! -f "$passwords_file" ]];
	then	
		echo "The path you entered was not found. Please type in a valid path"
		echo "--------------------------------------------------"
		passlist
	else
		echo "Great! The tool will use your custom password credentials file" | tee -a "$or/report.txt"
		echo "--------------------------------------------------"
fi
}

#The script will brute force the target using hydra
brute_force(){
echo "The tool will start to brute force your target, please wait.."
hydra -L $users_file -P $passwords_file $user_service://$chosen_host > $ol/hydra_scan.txt 2> /dev/null
if ! grep -q "0 valid password found" $ol/hydra_scan.txt;
    then
        echo "--------------------------------------------------"
        echo "SUCCESS! The tool has successfully brute forced your target." | tee -a "$or/report.txt"
        match=$(grep -B 1 -i "password found" $ol/hydra_scan.txt)
        userfound=$(echo "$match" | awk -F 'login: ' '{print $2}' | awk '{print $1}')
        passfound=$(echo "$match" | awk -F 'password: ' '{print $2}' | awk '{print $1}')
        echo -e "\n[+] Username: $userfound" | tee -a "$or/report.txt"
        echo "[+] Password: $passfound" | tee -a "$or/report.txt"
        echo "--------------------------------------------------"
        read -p "Would you like to brute force another host? [y/n]" ua3
        if [[ $ua3 = "y" ]];
            then
                echo "Ok..."
                sleep 1
                service_bf
                userlist
                passlist
                brute_force
            else
                :
        fi
    else
        echo "--------------------------------------------------"
        echo "Sadly, The tool was not able to brute force your target." | tee -a "$or/report.txt"
        read -p "Would you like to brute force a different service/host? [y/n]" ua3
        if [[ $ua3 = "y" ]];
            then
                echo "Ok..."
                sleep 1
                service_bf
                userlist
                passlist
                brute_force
            else
                :
        fi
fi
}

search_results(){
    echo "--------------------------------------------------"
    read -p "Would you like to search inside the report logs? [y/n]: " ua5
    if [[ "$ua5" == "y" ]]; then
        read -p "Enter keyword to search for (like cve,ssh,open...): " keyword
        echo "Searching results for $keyword..."
        grep -rni -- "$keyword" "$or" "$ol"
    fi
}

#The script will ask the user if he wants to save all the results into a zip file
function zip_results(){
    echo "--------------------------------------------------"
    read -p "Would you like to save all of the results into a zip file? [y/n]" ua4
    if [[ $ua4 = "y" ]];
            then
                echo "Finalizing and zipping full results..."
                zip -q -r "./$ud/results.zip" "$ud/logs_$ts" "$ud/reports_$ts"
                echo "DONE :)"
            else
                :
    fi
}

#The script will display final results
final_results(){
    echo "--------------------------------------------------"
    echo "Final Summary:"
    echo -e "\nDiscovered hosts and open ports:"
    cat "$or/hosts.txt"
    echo "--------------------------------------------------"
    echo "Found Usernames: ${userfound:-None}"
    echo "Found Passwords: ${passfound:-None}"
    echo "--------------------------------------------------"
    echo "All results are saved at: $(pwd)/$ud"
}

script_duration(){
end_time=$(date +%s)
duration=$((end_time - start_time))
echo -e "[+] The tool ran successfully and took $duration seconds."
}

root_check
hello
reporting
tools_check
valid_IP
scanning
vulnerabilities
service_bf
userlist
passlist
brute_force
search_results
zip_results
final_results
script_duration