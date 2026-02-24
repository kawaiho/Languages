SELECT    TO_CHAR( ROWNUM - 1 ) AS ROWKEY
        , ROWNUM
        , ''                    AS CHECKED
        , ASSETS_NO
        , REVISION
        , ASSETS_NO_SRC
        , ASSETS_NAME
        , MODEL_NUMBER
        , AMOUNT
        , AMOUNT_LINK
        , APPROVAL_NO
        , APPROVAL_BNO
        , DIVIDED_AMT
        , REMARKS
        , DIVIDED_DATE
FROM  (
        SELECT    C_L210D.ASSETS_NO
                , C_L210D.REVISION
                , C_L210D.ASSETS_NO || C_L210D.REVISION         AS ASSETS_NO_SRC
                , C_L210D.ASSETS_NAME
                , C_L210D.MODEL_NUMBER
                , C_L210D.AMOUNT
                , C_L210D.ASSETS_NO || C_L210D.REVISION         AS AMOUNT_LINK
                , C_L210D.APPROVAL_NO
                , C_L210D.APPROVAL_BNO
                , C_L209D.DIVIDED_AMT
                , C_L209D.REMARKS
                , TO_CHAR( C_L209D.DIVIDED_DATE, 'YYYY/MM/DD' ) AS DIVIDED_DATE
        FROM      C_L209D
        LEFT JOIN C_L210D
          ON      C_L209D.CCN       = C_L210D.CCN
              AND C_L209D.ASSETS_NO = C_L210D.ASSETS_NO
              AND C_L209D.REVISION  = C_L210D.REVISION
        WHERE     C_L209D.CCN       = :ccn
              AND C_L209D.PO_NUM    = :po_num
        ORDER BY  C_L210D.ASSETS_NO
                , C_L210D.REVISION
      )