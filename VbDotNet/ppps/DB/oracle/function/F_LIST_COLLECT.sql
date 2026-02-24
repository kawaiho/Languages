CREATE OR REPLACE FUNCTION LIST_COLLECT (
    P_ARRAY VARCHAR2_ARRAY,
    P_DELIMITER IN VARCHAR2 := NULL
)
RETURN VARCHAR2
IS
    vList      VARCHAR2(32767);
    vListCount PLS_INTEGER;
BEGIN
    vListCount := P_ARRAY.COUNT;
    IF (vListCount >= 1) THEN
        vList := P_ARRAY(1);
    END IF;
    --
    FOR i in 2..vListCount LOOP
        IF (LENGTH(vList) + LENGTH(P_ARRAY(i)) >= 4000) THEN
            EXIT;
        ELSE
            vList := vList || P_DELIMITER || P_ARRAY(i);
        END IF;              
    END LOOP;
    RETURN vList;
END;