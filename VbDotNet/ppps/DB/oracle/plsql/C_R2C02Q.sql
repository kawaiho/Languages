CREATE OR REPLACE PACKAGE C_R2C02Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : GloviaG2用生産部品表逆展開モジュール
  概要   : 指定された子品番情報を元に部品表を検索し、親部品の一覧を検索する機能
  引数   : P_PROCESS_ID         :プロセスID                                8桁で1処理単位で一意となりえるIDを指定
           P_CCN                :会社コード                                PEVEを指定
           P_ITEM               :品番                                      子となるITEMを指定
           P_REVISION           :版数                                      子となるREVISIONを指定
           P_BCR_TYPE           :BCR種別                                   ’CUR’固定
           P_EFFDATE            :有効日                                    展開の基準となる日を指定
           P_ENDFLG             :終了フラグ              デフォルト　NULL  'Y：品目の有効日チェックを行う
           P_ENDDEPLOY          :展開終了指定            デフォルト　NULL  使用しないパラメータ
           P_ITEMALT            :代替品目指定            デフォルト　NULL  使用しないパラメータ
           P_DMY_PASS           :ダミー透過指定          デフォルト　NULL  Y：ダミー透過する
           P_ML                 :多段階展開指定          デフォルト　M     1段階か多段階の指定（S：１段展開、M：多段展開）
           P_TOPITEM            :TOP品指定               デフォルト　NULL  画面に指定された検索条件（Y：TOP品のみ表示）
           P_STATUS             :ステータス              デフォルト　FIX   画面に指定された検索条件（W1：ワーク１、W2：ワーク２、FIX：承認済）
           P_BATTERYCLASS       :電池区分                デフォルト　NULL  画面に指定された検索条件　※未設定も可
           P_BATTERYMAJORCLASS  :電池大区分              デフォルト　NULL  画面に指定された検索条件　※未設定も可
           P_FACTORY            :生産工場                デフォルト　NULL  画面に指定された検索条件　※未設定も可


  名前   : C_R2C02Q
  履歴   :
    2017-11-16  CR)Hayakawa   流用新規作成（流用元：C_R2C01Q）
    2018-03-08  FJ)Shige      V1.001    修正   ITEM_CCN.USER_ALPHA2の参照先誤りの修正
    2018-03-09  CR)Tatami     V1.002    修正   USER_ALPHA2から切り出した日付文字列のTRIMがされていない問題を修正
*******************************************************************************/

PROCEDURE MAIN(P_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                   CCN.CCN%TYPE,
               P_ITEM                  BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_EFFDATE               DATE,
               P_ENDFLG                VARCHAR2 DEFAULT NULL,
               P_ENDDEPLOY             VARCHAR2 DEFAULT NULL,
               P_ITEMALT               VARCHAR2 DEFAULT NULL,
               P_DMY_PASS              VARCHAR2 DEFAULT NULL,
               P_ML                    VARCHAR2 DEFAULT 'M',
               P_TOPITEM               VARCHAR2 DEFAULT NULL,
               P_STATUS                VARCHAR2 DEFAULT 'FIX',
               P_BATTERYCLASS          VARCHAR2 DEFAULT NULL,
               P_BATTERYMAJORCLASS     VARCHAR2 DEFAULT NULL,
               P_FACTORY               VARCHAR2 DEFAULT NULL);

PROCEDURE INS_BOM_DISP_ORDER(iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
							iP_ITEM                  BOM.ITEM%TYPE,
							iP_REVISION              BOM.REVISION%TYPE,
							iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
							iP_EFFDATE               DATE,
							iP_DMY_PASS              VARCHAR2,
							iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
							iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1);

END C_R2C02Q;
/


CREATE OR REPLACE PACKAGE BODY C_R2C02Q AS

/*************************************************/
/* メイン処理                                    */
/*************************************************/
PROCEDURE MAIN(P_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                   CCN.CCN%TYPE,
               P_ITEM                  BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_EFFDATE               DATE,
               P_ENDFLG                VARCHAR2 DEFAULT NULL,
               P_ENDDEPLOY             VARCHAR2 DEFAULT NULL,
               P_ITEMALT               VARCHAR2 DEFAULT NULL,
               P_DMY_PASS              VARCHAR2 DEFAULT NULL,
               P_ML                    VARCHAR2 DEFAULT 'M',
               P_TOPITEM               VARCHAR2 DEFAULT NULL,
               P_STATUS                VARCHAR2 DEFAULT 'FIX',
               P_BATTERYCLASS          VARCHAR2 DEFAULT NULL,
               P_BATTERYMAJORCLASS     VARCHAR2 DEFAULT NULL,
               P_FACTORY               VARCHAR2 DEFAULT NULL) IS

    nBomCount                          NUMBER;
    nItemInvalidCheck                  NUMBER;
	vEFFDATE                           VARCHAR2(8);

    --品目マスタから読み替える品番の一覧を取得するためのカーソル
    CURSOR CUR_YOMIKAE (
                         iP_PROCESS_ID        S_MLBOM.PROCESS_ID%TYPE,
                         iP_BATTERYMAJORCLASS VARCHAR2,
                         iP_BATTERYCLASS      VARCHAR2,
                         iP_FACTORY           VARCHAR2,
                         iP_ITEM              BOM.ITEM%TYPE,
                         iP_REVISION          BOM.REVISION%TYPE,
						 iP_EFFDATE           VARCHAR2
                          ) IS
	    WITH SUB1 AS (
	    SELECT A.ITEM
	          ,A.REVISION
	          ,B1.HPL
	          ,C.USER_ALPHA3
	          ,A.LVL_
	          ,A.SML_BOM_KEY
	          ,B2.PHANTOM
	          ,A.ITM_SRCE_ITEM
	          ,A.ITM_SRCE_REV
	          ,SUBSTR(B2.USER_ALPHA2,1,1) SWITCHING_DIV
                  ,NVL(TRIM(SUBSTR(B2.USER_ALPHA2,2,8)) , '19000101') EFFBEG
	          ,NVL(TRIM(SUBSTR(B2.USER_ALPHA2,10,8)) , '20991231') EFFEND
	      FROM S_MLBOM A
	          ,ITEM B1
	          ,ITEM_CCN B2
	          ,HPL C
	     WHERE A.PROCESS_ID = iP_PROCESS_ID
	       AND A.PLANNED = 'Y'
	       AND A.MASTSCHED = '1'
	       AND A.ITEM = B1.ITEM
	       AND A.REVISION = B1.REVISION
	       AND B2.ITEM = B1.ITEM
	       AND B2.REVISION = B1.REVISION
	       AND B1.HPL = C.HPL(+)
	    )
	    SELECT D1.ITEM
	          ,D1.REVISION
	          ,SUB1.LVL_ + 1 AS LVL_
	          ,SUB1.SML_BOM_KEY || LPAD(ROWNUM,4,0) AS SML_BOM_KEY_2
	          ,SUB1.SML_BOM_KEY
	          ,SUB1.PHANTOM
                  ,SUB1.ITM_SRCE_ITEM
                  ,SUB1.ITM_SRCE_REV
                  ,SUB1.ITEM AS SUB1_ITEM
                  ,SUB1.REVISION AS SUB1_REV
	          ,SUB1.SWITCHING_DIV
	          ,SUB1.EFFBEG
	          ,SUB1.EFFEND
	      FROM SUB1
	          ,ITEM D1
	          ,ITEM_CCN D2
	          ,HPL     E
--2018/03/08 MOD-S by FJ)Shige V1.001
--	     WHERE SUBSTR(D2.USER_ALPHA2,28,1) = 'Y' /* DEVELOPED_FROM */
	     WHERE SUBSTR(D2.USER_ALPHA2,18,1) = 'Y' /* DEVELOPED_FROM */
--2018/03/08 MOD-E
	       AND D2.ITEM = D1.ITEM
	       AND D2.REVISION = D1.REVISION
	       AND (
	             (NVL(iP_BATTERYMAJORCLASS,' ') = ' ' AND SUB1.HPL = D1.HPL )
	          OR
	             (NVL(iP_BATTERYMAJORCLASS,' ') = 'Y' AND NVL(iP_BATTERYCLASS,' ') <> ' ' AND SUB1.USER_ALPHA3 = E.USER_ALPHA3 AND SUB1.HPL = iP_BATTERYCLASS)
	            )
           AND E.HPL = D1.HPL
-- 再展開TOの品目は有効日チェックを行う。
           AND (
	            (SUBSTR(D2.USER_ALPHA2,1,1) = '0') /* SWITCHING_DIV */
	             OR
	            (SUBSTR(D2.USER_ALPHA2,1,1) = '1'
                 AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,2,8)) , '19000101') <= iP_EFFDATE
	             AND NVL(TRIM(SUBSTR(D2.USER_ALPHA2,10,8)) , '20991231') > iP_EFFDATE
	             )
               )
	       AND ((NVL(iP_FACTORY,' ') <> ' '
	            AND EXISTS (
	                    SELECT
	                        *
	                    FROM
	                        C_R106D E
	                    WHERE
	                        E.ITEM     = D1.ITEM
	                    AND E.REVISION = D1.REVISION
	                    AND E.MAS_LOC  = iP_FACTORY
	                   )
	            ) OR (NVL(iP_FACTORY,' ') = ' ' ))
      ORDER BY
              D1.ITEM
             ,D1.REVISION;

BEGIN
    vEFFDATE := TO_CHAR(P_EFFDATE, 'YYYYMMDD');

    --2．部品表正展開ワークの削除
    DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID ;

    --3．親レコードの作成
    --1)    部品表正展開ワークへの親レコードの登録
    INSERT INTO S_MLBOM
        (
            PROCESS_ID
           ,SML_BOM_KEY
           ,ITEM
           ,REVISION
           ,ALT
           ,BCR_ALT
           ,LVL_
           ,QTY
           ,ITEM_CCN_MAKE
           ,EFFBEG
           ,EFFEND
           ,PLANNED
        )
        SELECT
            --パラメータ．プロセスID
             P_PROCESS_ID
            --「0000」固定
            ,'0000'
            --パラメータ.品目
            ,P_ITEM
            --パラメータ.版数
            ,P_REVISION
            --空白1文字
            ,' '
            --空白1文字
            ,' '
            --階層
            ,1
            --パラメータ.数量
            ,1
            -- MAKE
            ,ITC.MAKE
            -- EFFBEG
            ,CASE SUBSTR(ITC.USER_ALPHA2,2,8)
              WHEN NULL THEN NULL
              WHEN '        ' THEN NULL
              ELSE TO_DATE(SUBSTR(ITC.USER_ALPHA2,2,8), 'YYYYMMDD') END AS EFFBEG /* EFFBEG */
            -- EFFEND
            ,CASE SUBSTR(ITC.USER_ALPHA2,10,8)
              WHEN NULL THEN NULL
              WHEN '        ' THEN NULL
              ELSE TO_DATE(SUBSTR(ITC.USER_ALPHA2,10,8) , 'YYYYMMDD') END AS EFFEND /* EFFEND */
            -- 再展開FROM
            ,NVL(SUBSTR(ITC.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
        FROM
            ITEM_CCN ITC
        WHERE
            ITC.ITEM     = P_ITEM
        AND ITC.REVISION = P_REVISION
        ;

    --Top品番の有効日チェック
    SELECT
        count(1)
    INTO
        nItemInvalidCheck
    FROM
        ITEM_CCN D
    WHERE  (
            (SUBSTR(D.USER_ALPHA2,1,1) = '0')
             OR
            (SUBSTR(D.USER_ALPHA2,1,1) = '1'
             AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,2,8)) , '19000101') <= vEFFDATE
             AND NVL(TRIM(SUBSTR(D.USER_ALPHA2,10,8)) , '20991231') > vEFFDATE
             )
           )
    AND ITEM          = P_ITEM
    AND REVISION      = P_REVISION;

    --１件だった場合、処理終了
    IF nItemInvalidCheck = 0 THEN
        RETURN;
    END IF;

    --4．子レコードの作成
      --①号口部品表の項目の親、子品目のうち、子品目を検索する条件を設定します。
      --②検索したデータを部品表正展開ワークへ追加
    INS_BOM_DISP_ORDER(    P_PROCESS_ID
						,P_ITEM
						,P_REVISION
						,P_BCR_TYPE
						,P_EFFDATE
						,P_DMY_PASS
						,P_ML
						,P_STATUS
						);

    --パラメータに指定された品目自身が末端かどうかを調べる。
    --S_MLBOMの件数を取得
    SELECT
        COUNT(*)
    INTO
        nBomCount
    FROM
        S_MLBOM
    WHERE
        PROCESS_ID = P_PROCESS_ID;

    --１件だった場合、末端と判定
    IF nBomCount = 1 THEN
		UPDATE S_MLBOM
		SET
			MASTSCHED = '1'
		WHERE
			PROCESS_ID    = P_PROCESS_ID
        AND ITEM          = P_ITEM
        AND REVISION      = P_REVISION;
    END IF;

    --③号口部品表では繋がっていないデータを再度構成展開する処理
    FOR vRec IN CUR_YOMIKAE( P_PROCESS_ID
                            ,P_BATTERYMAJORCLASS
                            ,P_BATTERYCLASS
                            ,P_FACTORY
                            ,P_ITEM
                            ,P_REVISION
							,vEFFDATE
                            )
    LOOP

        IF ((NVL(P_ML,' ')='S' AND vRec.PHANTOM <> 'Y' AND vRec.LVL_ < 1)
             OR
            (NVL(P_ML,' ')='M' AND vRec.LVL_ < 999)
             OR
            (NVL(P_ML,' ') NOT IN ('S','M') AND vRec.LVL_ = vRec.LVL_)
           ) THEN
        IF (
	            (vRec.SWITCHING_DIV = '0')
	             OR
	            (vRec.SWITCHING_DIV = '1' AND NVL(vRec.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= P_EFFDATE
	                                   AND NVL(vRec.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) > P_EFFDATE)) THEN

        --カーソルで取得したデータを部品表正展開ワークへ追加
        INSERT INTO S_MLBOM
            (
                PROCESS_ID
               ,SML_BOM_KEY
               ,ITEM
               ,REVISION
               ,ALT
               ,BCR_ALT
               ,LVL_
               ,QTY
               ,ITEM_CCN_MAKE
               ,EFFBEG
               ,EFFEND
               ,ITM_SRCE_ITEM
               ,ITM_SRCE_REV
            ) VALUES (
               P_PROCESS_ID
               ,vRec.SML_BOM_KEY_2 || '0000'
               ,vRec.ITEM
               ,vRec.REVISION
               ,' '
               ,' '
               ,vRec.LVL_
               ,1
               ,vRec.PHANTOM
               ,NULL
               ,NULL
               ,vRec.ITM_SRCE_ITEM
               ,vRec.ITM_SRCE_REV
            );

            UPDATE S_MLBOM
              SET MASTSCHED = '0'
            WHERE PROCESS_ID  = P_PROCESS_ID
              AND SML_BOM_KEY like vRec.SML_BOM_KEY || '%';

        --正展開を実施************************************************
	    --再起WITH句を使用して,階層検索を行う

	    INS_BOM_DISP_ORDER(   P_PROCESS_ID
							,vRec.ITEM
							,vRec.REVISION
							,P_BCR_TYPE
							,P_EFFDATE
							,P_DMY_PASS
							,P_ML
                            ,P_STATUS
                            ,vREC.SML_BOM_KEY_2
                            ,vREC.LVL_
						);

        END IF;
        END IF;
    END LOOP;

    --パラメータの品目を末端と判定していた場合、元に戻す
    IF nBomCount = 1 THEN
		UPDATE S_MLBOM
		SET
			MASTSCHED = '0'
		WHERE
			PROCESS_ID    = P_PROCESS_ID
        AND ITEM          = P_ITEM
        AND REVISION      = P_REVISION;
    END IF;


    --6．逆展開ワークの削除
    DELETE C_A301D WHERE PROCESS_ID = P_PROCESS_ID ;

    --7．逆展開ワークへの挿入

    IF NVL(P_TOPITEM,' ') = 'Y' THEN

        --パラメータ.TOP品指定の場合

        --1)逆展開ワークへTOP品のみレコードの登録
        --パラメータ.品目の情報を登録
        INSERT INTO C_A301D
            (
	             PROCESS_ID
	            ,C_A301D_GROUP_KEY
	            ,SML_BOM_KEY
	            ,ITEM
	            ,REVISION
	            ,ALT
	            ,BCR_ALT
	            ,LVL_
	            ,QTY
	            ,ITEM_CCN_MAKE
	            ,EFFBEG
	            ,EFFEND
            ) VALUES (
	             P_PROCESS_ID
	            ,'00000'
	            ,'0000'
	            ,P_ITEM
	            ,P_REVISION
	            ,NULL
	            ,NULL
	            ,0
	            ,NULL
	            ,NULL
	            ,NULL
	            ,NULL
            );

        --TOP品の登録
        INSERT INTO C_A301D (PROCESS_ID,C_A301D_GROUP_KEY,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ITEM_CCN_MAKE,EFFBEG,EFFEND)
        SELECT
            P_PROCESS_ID
           ,'00000'
           ,TO_CHAR(ROWNUM,'FM0000')
           ,A.ITEM
           ,A.REVISION
           ,NULL
           ,NULL
           ,1
           ,NULL
           ,NULL
           ,NULL
           ,NULL
        FROM
            (
	           SELECT
	                ITEM
	               ,REVISION
	           FROM
	                S_MLBOM
	            WHERE
	                PROCESS_ID = P_PROCESS_ID
	            AND MASTSCHED = '1'
	            GROUP BY
	                ITEM
	               ,REVISION
                ORDER BY
	                ITEM
	               ,REVISION
            ) A;
    ELSE
        --2)逆展開ワークへのレコードの登録
        INSERT INTO C_A301D (PROCESS_ID,C_A301D_GROUP_KEY,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ITEM_CCN_MAKE,EFFBEG,EFFEND,ITM_SRCE_ITEM,ITM_SRCE_REV,BOM_USEQ)
        SELECT
            P_PROCESS_ID
           ,'00000'
           ,SML_BOM_KEY
           ,ITEM
           ,REVISION
           ,ALT
           ,BCR_ALT
           ,LVL_
           ,QTY
           ,ITEM_CCN_MAKE
           ,EFFBEG
           ,EFFEND
           ,ITM_SRCE_ITEM
           ,ITM_SRCE_REV
           ,BOM_USEQ
        FROM
            S_MLBOM
        WHERE
            PROCESS_ID = P_PROCESS_ID;

    END IF;

END MAIN;

/*************************************************/
/* 逆展開 INSERT                                 */
/* ソート指定：DISP_ORDER                        */
/*************************************************/
PROCEDURE INS_BOM_DISP_ORDER(iP_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
							iP_ITEM                  BOM.ITEM%TYPE,
							iP_REVISION              BOM.REVISION%TYPE,
							iP_BCR_TYPE              BOM.BCR_TYPE%TYPE,
							iP_EFFDATE               DATE,
							iP_DMY_PASS              VARCHAR2,
							iP_ML                    VARCHAR2,
                            iP_STATUS                VARCHAR2,
							iSML_BOM_KEY             VARCHAR2 DEFAULT NULL,
                            iLVL_                    NUMBER   DEFAULT -1) IS

BEGIN

    --4．子レコードの作成
      --①号口部品表の項目の親、子品目のうち、子品目を検索する条件を設定します。
      --②検索したデータを部品表正展開ワークへ追加

    INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ITEM_CCN_MAKE,EFFBEG,EFFEND,PHANTOM,PLANNED,MASTSCHED,PRP,ITM_SRCE_ITEM,ITM_SRCE_REV,BOM_USEQ)
    WITH REC(LVL,BOM_DIV,BCR_TYPE,ITEM,REVISION,BCR_ALT,DISP_ORDER,COMP_ITEM,COMP_REV,BALLOON,PHANTOM,ALT_COMP,COMP_QTY,MAKE,EFFBEG,EFFEND,DEVELOPED_TO,BOM_USEQ)AS(
    SELECT 2
          ,' ' AS BOM_DIV
          ,X.BCR_TYPE
          ,X.ITEM
          ,X.REVISION
          ,X.BCR_ALT
          ,X.BOM_USEQ AS DISP_ORDER
          ,X.COMP_ITEM
          ,X.COMP_REV
          ,X.BALLOON
          ,Y.PHANTOM
          ,X.ALT_COMP
          ,X.COMP_QTY
          ,Y.MAKE
          ,X.EFFBEG
          ,X.EFFEND
          ,NVL(SUBSTR(Y.USER_ALPHA2,18,1) , ' ') AS DEVELOPED_FROM
          ,X.BOM_USEQ
      FROM
           BOM X
          ,ITEM_CCN Y
     WHERE X.BCR_TYPE  = iP_BCR_TYPE
       AND X.COMP_ITEM = iP_ITEM
       AND X.COMP_REV  = iP_REVISION
       AND Y.ITEM      = X.ITEM
       AND Y.REVISION  = X.REVISION
-- 構成の有効日はBOMでみる
       AND (
            NVL(X.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE
            AND NVL(X.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) > iP_EFFDATE
           )
     UNION ALL
    SELECT CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND ( B.PHANTOM = 'Y' )  THEN A.LVL ELSE A.LVL+1 END
          ,' ' AS BOM_DIV
          ,P.BCR_TYPE
          ,P.ITEM
          ,P.REVISION
          ,P.BCR_ALT
          ,P.BOM_USEQ AS DISP_ORDER
          ,P.COMP_ITEM
          ,P.COMP_REV
          ,P.BALLOON
          ,B.PHANTOM
          ,P.ALT_COMP
          ,CASE WHEN NVL(iP_DMY_PASS,' ') = 'Y' AND C.PHANTOM = 'Y' THEN A.COMP_QTY * P.COMP_QTY ELSE P.COMP_QTY END
          ,B.MAKE
          ,P.EFFBEG
          ,P.EFFEND
          ,NVL(SUBSTR(B.USER_ALPHA2,19,1) , ' ') AS DEVELOPED_TO
          ,P.BOM_USEQ
      FROM REC A
          ,BOM P
          ,ITEM_CCN B
          ,ITEM B2
          ,ITEM_CCN C
          ,HPL H
     WHERE P.BCR_TYPE  = A.BCR_TYPE
       AND P.BCR_ALT   = A.BCR_ALT
       AND P.COMP_ITEM = A.ITEM
       AND P.COMP_REV  = A.REVISION
       AND NVL(P.EFFBEG , TO_DATE('19000101', 'YYYYMMDD')) <= iP_EFFDATE
       AND NVL(P.EFFEND , TO_DATE('20991231', 'YYYYMMDD')) >= iP_EFFDATE
       AND B.ITEM     = P.ITEM
       AND B.REVISION = P.REVISION
       AND B2.ITEM     = B.ITEM
       AND B2.REVISION = B.REVISION
       AND C.ITEM     = P.COMP_ITEM
       AND C.REVISION = P.COMP_REV
       AND B2.HPL      = H.HPL(+)
       AND ((NVL(iP_ML,' ')='S' AND B.PHANTOM <> 'Y' AND A.LVL < 1)
             OR
            (NVL(iP_ML,' ')='M' AND A.LVL < 999)
             OR
            (NVL(iP_ML,' ') NOT IN ('S','M') AND A.LVL = A.LVL)
           )
    )
    SEARCH DEPTH FIRST BY DISP_ORDER,ITEM,REVISION,BOM_USEQ SET SORTKEY
    CYCLE BOM_DIV , BCR_TYPE , ITEM , REVISION , BCR_ALT , DISP_ORDER SET ISLOOP TO 'Y'DEFAULT 'N'
    SELECT iP_PROCESS_ID
          ,iSML_BOM_KEY || LPAD(REC.SORTKEY, 4, 0)
          ,REC.ITEM
          ,REC.REVISION
          ,REC.ALT_COMP
          ,REC.BCR_ALT
          ,CASE
             WHEN iLVL_ = -1 THEN
               REC.LVL
             ELSE
               iLVL_ + REC.LVL -1
           END
          ,REC.COMP_QTY
          ,REC.MAKE
          ,REC.EFFBEG
          ,REC.EFFEND
          ,REC.PHANTOM
          ,REC.DEVELOPED_TO
          ,CASE WHEN LEAD(LVL) OVER(ORDER BY SORTKEY) > LVL THEN 0 ELSE 1 END AS ISLEAF
          ,ISLOOP
          ,REC.COMP_ITEM
          ,REC.COMP_REV
          ,REC.BOM_USEQ
      FROM REC
     WHERE ((NVL(iP_DMY_PASS,' ') = 'Y'
       AND  NOT(REC.PHANTOM = 'Y' AND REC.DEVELOPED_TO <> 'Y' ))
        OR (NVL(iP_DMY_PASS,' ')  <>  'Y'
       AND REC.PHANTOM            =  REC.PHANTOM
       AND REC.DEVELOPED_TO     =  REC.DEVELOPED_TO
            ));

END INS_BOM_DISP_ORDER;


END C_R2C02Q;
/
