BEGIN {
    # flag value constants
    ON = -1
    OFF = 0
    # warning flag
    warning = OFF
    # return code
    rc = 100
}
{
    # normal end
    if ($5 == "X0002" && warning == OFF) {
        rc = 0
        next
    }
    # warning end
    if ($5 == "X0008") {
        rc = 1
        warning = ON
        next
    }
    # abnormal end
    if ($5 == "X0009") {
        rc = 100
        exit
    }
    # exception end
    if ($5 == "X9999") {
        rc = 100
        exit
    }
    # normal end
    if ($5 == "X002I" && warning == OFF) {
        rc = 0
        next
    }
    # warning end
    if ($5 == "X008W") {
        rc = 1
        warning = ON
        next
    }
    # abnormal end
    if ($5 == "X009E") {
        rc = 100
        exit
    }
    # exception end
    if ($5 == "X999E") {
        rc = 100
        exit
    }
}
END {
    print rc
}
