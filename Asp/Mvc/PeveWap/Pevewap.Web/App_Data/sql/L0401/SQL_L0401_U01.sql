UPDATE  C_L210D
SET     (
            AMOUNT
          , LOCK_DATE
          , LOCK_TIME
          , UPDATE_DTM
          , UPDATE_PROGRAM
          , UPDATE_ID
        )
      = (
            SELECT    AMOUNT
                    , TRUNC( SYSDATE )
                    , TO_CHAR( SYSDATE, 'HH24MISS' )
                    , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
                    , :update_program
                    , :update_id
            FROM  (
                    SELECT      L210.CCN
                              , L210.ASSETS_NO
                              , L210.REVISION
                              , SUM( L209.DIVIDED_AMT )   AS AMOUNT
                    FROM        C_L210D L210
                    INNER JOIN  C_L209D L209
                      ON        L210.CCN        = L209.CCN
                            AND L210.ASSETS_NO  = L209.ASSETS_NO
                            AND L210.REVISION   = L209.REVISION
                    WHERE       L210.CCN        = :ccn
                            AND L210.ASSETS_NO  = :assets_no
                            AND L210.REVISION   = :revision
                    GROUP BY    L210.CCN
                              , L210.ASSETS_NO
                              , L210.REVISION
                  )
        )
WHERE   CCN       = :ccn
    AND ASSETS_NO = :assets_no
    AND REVISION  = :revision
    AND STATUS    = :status