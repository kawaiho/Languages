{
	if ($5 == "X0000") {
		next
	}
	if ($5 == "X0001") {
		next
	}
	if ($5 == "X0002") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X0008") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X0009") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X9999") {
		printf "%s %s %s %s %s %s \n",  $3, $4, $5, $1, $2, $6
		next
	}
	if ($5 == "X000I") {
		next
	}
	if ($5 == "X001I") {
		next
	}
	if ($5 == "X002I") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X008W") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X009E") {
		printf "%s %s %s %s %s \n",  $3, $4, $5, $1, $2
		next
	}
	if ($5 == "X999E") {
		printf "%s %s %s %s %s %s \n",  $3, $4, $5, $1, $2, $6
		next
	}
}
