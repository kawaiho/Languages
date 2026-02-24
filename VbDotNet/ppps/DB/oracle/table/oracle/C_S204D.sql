------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS送受信JOB実行履歴
-- 　　英名（実名）：C_S204D
--                                   2018/04/12(Thu) 18:03:03
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S204D_BACK AS SELECT * FROM C_S204D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S204D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S204D (
    JOB_NO                          VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- TOPICS送受信管理NO
    PROC_NAME                       VARCHAR2(50) DEFAULT ' '  NOT NULL ,    -- 処理名
    FILE_NAME                       VARCHAR2(60) DEFAULT ' '  NOT NULL ,    -- ファイル名
    TRANSFER_DIV                    VARCHAR2(1) DEFAULT ' ' ,               -- 送受信区分
    RESULT_CODE                     VARCHAR2(6) DEFAULT ' ' ,               -- 処理結果
    TOTAL_COUNT                     NUMBER(11,4) DEFAULT 0 ,                -- 総件数
    SUCCESS_COUNT                   NUMBER(11,4) DEFAULT 0 ,                -- 成功件数
    ERROR_COUNT                     NUMBER(11,4) DEFAULT 0 ,                -- 失敗件数
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ユーザ英字１
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ユーザ英字２
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ユーザ英字３
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ユーザ数字１
    USER_NUM2                       NUMBER(13,4) DEFAULT 0 ,                -- ユーザ数字２
    USER_NUM3                       NUMBER(15,4) DEFAULT 0 ,                -- ユーザ数字３
    USER_DATE                       DATE ,                                  -- ユーザ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ユーザ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 24903K NEXT 2491K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S204D IS 'TOPICS送受信JOB実行履歴';

COMMENT ON COLUMN C_S204D.JOB_NO IS 'TOPICS送受信管理NO';
COMMENT ON COLUMN C_S204D.PROC_NAME IS '処理名';
COMMENT ON COLUMN C_S204D.FILE_NAME IS 'ファイル名';
COMMENT ON COLUMN C_S204D.TRANSFER_DIV IS '送受信区分';
COMMENT ON COLUMN C_S204D.RESULT_CODE IS '処理結果';
COMMENT ON COLUMN C_S204D.TOTAL_COUNT IS '総件数';
COMMENT ON COLUMN C_S204D.SUCCESS_COUNT IS '成功件数';
COMMENT ON COLUMN C_S204D.ERROR_COUNT IS '失敗件数';
COMMENT ON COLUMN C_S204D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S204D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S204D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S204D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S204D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S204D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S204D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S204D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S204D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S204D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S204D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S204D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S204D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S204D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S204D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S204D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S204D
    ADD CONSTRAINT PK_C_S204D PRIMARY KEY (JOB_NO,PROC_NAME,FILE_NAME)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

