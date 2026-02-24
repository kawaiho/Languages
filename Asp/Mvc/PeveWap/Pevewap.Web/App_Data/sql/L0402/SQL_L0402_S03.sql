SELECT    L210D.*
        , CASE
            --- 第３営業日を超えたら当月以降のみ可能
            WHEN CAL_DATE( 'PEVE', TRUNC( SYSDATE, 'MONTH' ), 3, 'CUR', '001' ) < TO_DATE( TO_CHAR( SYSDATE, 'YYYY-MM-DD' ) ) THEN CASE
              WHEN L210D.REPAY_DATE IS NULL OR TO_CHAR( L210D.REPAY_DATE, 'YYYYMM' ) < TO_CHAR( SYSDATE, 'YYYYMM' ) THEN  '0'
              ELSE                                                                                                        '1'
              END
            -- 第３営業日までは前月でもよい
            ELSE CASE
              WHEN L210D.REPAY_DATE IS NULL OR TO_CHAR( L210D.REPAY_DATE, 'YYYYMM' ) < TO_CHAR( ADD_MONTHS( SYSDATE, - 1 ), 'YYYYMM' ) THEN '0'
              ELSE                                                                                                                          '1'
              END
          END AS REPAY_DATE_OK
FROM      C_L210D L210D
WHERE     L210D.CCN       = :CCN
      AND L210D.ASSETS_NO = :ASSETS_NO
      AND L210D.REVISION  = :REVISION
      AND L210D.STATUS    IN( :STATUS )
      #WHERE#