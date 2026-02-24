using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Text;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 処理予算単位設定メンテナンスコントローラ
    /// </summary>
    public class L0501Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="param">画面遷移パラメータ</param>
        /// <returns></returns>
        public ActionResult Load(L0501Model model, [Bind(Include = "BUDGET_UM, BUDGET_NAME, MBR_CODE, MBR_UID, MBR_NAME, DEP_CODE, DEP_NAME")] L0501Model.L0501Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0501Model.L0501Query)query;
                    // 検索結果をセッションから取得する。
                    if (Session[SystemConst.SESSION_KEY.L0501_RESULT] != null)
                        model.Result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                    if (string.IsNullOrEmpty(Request.QueryString.ToString()))
                        //初期表示以外の場合はモデルをそのまま返す。
                        return View("Index", model);
                    else
                    {
                        // クエリ文字列有りで呼び出された場合、モデルにセットする。
                        var row = model.Result.Table.AsEnumerable().FirstOrDefault(r => r[model.Result.ROWNUM.Name].ToString() == model.Query.SELECT_ROWNUM);
                        if (row != null)
                        {
                            if (!string.IsNullOrWhiteSpace(param.BUDGET_UM))
                                row[model.Result.BUDGET_UM.Name] = param.BUDGET_UM;
                            if (!string.IsNullOrWhiteSpace(param.BUDGET_NAME))
                                row[model.Result.BUDGET_NAME.Name] = param.BUDGET_NAME;
                            if (!string.IsNullOrWhiteSpace(param.MBR_UID))
                                row[model.Result.USER_ID.Name] = param.MBR_UID;
                            if (!string.IsNullOrWhiteSpace(param.MBR_UID))
                                row[model.Result.MBR_UID.Name] = param.MBR_UID;
                            if (!string.IsNullOrWhiteSpace(param.MBR_CODE))
                                row[model.Result.MBR_CODE.Name] = param.MBR_CODE;
                            if (!string.IsNullOrWhiteSpace(param.MBR_NAME))
                                row[model.Result.MBR_NAME.Name] = param.MBR_NAME;
                            if (!string.IsNullOrWhiteSpace(param.DEP_CODE))
                                row[model.Result.DEP_CODE.Name] = param.DEP_CODE;
                            if (!string.IsNullOrWhiteSpace(param.DEP_NAME))
                                row[model.Result.DEP_NAME.Name] = param.DEP_NAME;
                            //セッションに保持する
                            Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                        }
                        if (model.Query.SELECT_ROWNUM == "-1")
                        {
                            if (!string.IsNullOrWhiteSpace(param.MBR_CODE))
                                model.Query.MBR_CODE = param.MBR_CODE;
                            if (!string.IsNullOrWhiteSpace(param.MBR_UID))
                                model.Query.MBR_UID = param.MBR_UID;
                        }
                        return View("Index", model);
                    }
                }
                else
                    return Clear(model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// クリア
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Clear(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0501Transaction st = new L0501Transaction(this.Dao);
                model.Query = new L0501Model.L0501Query();
                model.Result = new L0501Model.L0501Result();
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0501Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                L0501Transaction st = new L0501Transaction(this.Dao);
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // システム日付をモデルにセット
                model.Query.SYSTEM_DATE = st.GetSysdate().Value.ToString("yyyyMMdd");
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                // 件数を待避
                model.Query.RESULT_COUNT = model.Result.Table.Rows.Count;
                // 検索条件のユーザIDを待避
                model.Query.SEARCHED_USER_ID = model.Query.MBR_UID;
                //条件部を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                // トランザクション
                L0501Transaction st = new L0501Transaction(this.Dao);
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                // システム日付をモデルにセット
                model.Query.SYSTEM_DATE = st.GetSysdate().Value.ToString("yyyyMMdd");
                st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = model.Query.TotalCount });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="tran">トランザクションクラス</param>
        /// <returns>true:OK false:NG</returns>
        private bool SearchValidation(L0501Model model, L0501Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                // 未入力チェック
                return true;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0501Model model = new L0501Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0501Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = true;
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Regist", SystemConst.HEADER_BUTTON.REGIST);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                base.OnActionExecuted(filterContext);
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 画面遷移
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索結果を復元する。
                L0501Model.L0501Result result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                L0501Transaction st = new L0501Transaction(Dao);
                st.SaveGridInputValue(model, result.Table);
                //変更結果をコミット
                result.Table.AcceptChanges();
                model.Result = result;
                if (model.Query.SELECT_ROWNUM == null) { model.Query.SELECT_ROWNUM = model.Query.SELECT_ROWIDX; }
                if (model.Query.SELECT_ROWIDX == null) { model.Query.SELECT_ROWIDX = model.Query.SELECT_ROWNUM; }
                if (model.Query.SELECT_ROWIDX != model.Query.SELECT_ROWNUM)
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0902:
                            //予算単位検索
                            model.Query.SELECT_ROWIDX = model.Query.SELECT_ROWNUM;
                            break;
                        case SystemConst.SCREEN_ID.L0906:
                            //ユーザコード検索
                            model.Query.SELECT_ROWNUM = model.Query.SELECT_ROWIDX;
                            break;
                    }
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                // セッションに保存
                Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        var row = model.GridEdit.FirstOrDefault(r => r.ROWKEY == model.Query.SELECT_ROWNUM);
                        if (row == null) throw new ApplicationException("予算単位が選択されていません");
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { BUDGET_UM = row.BUDGET_UM });
                        break;
                    case SystemConst.SCREEN_ID.L0906:
                        //ユーザコード検索
                        if (model.Query.SELECT_ROWIDX == "-1")
                        {
                            // 検索条件のユーザ検索の場合
                            L0906Model.L0906Query l0906query = new L0906Model.L0906Query();
                            l0906query.MBR_CODE = model.Query.MBR_CODE;
                            redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0906query);
                        }
                        else
                        {
                            // 明細のユーザ検索の場合
                            var urow = model.GridEdit.FirstOrDefault(r => r.ROWKEY == model.Query.SELECT_ROWIDX);
                            if (urow == null) throw new ApplicationException("ユーザが選択されていません");
                            redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, new { MBR_CODE = urow.MBR_CODE });
                        }
                        break;
                }
                return redirect;
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        ///  追加
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Add(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0501Transaction st = new L0501Transaction(Dao);
                if (Session[SystemConst.SESSION_KEY.L0501_RESULT] != null)
                {
                    //前回の検索結果を復元する。
                    L0501Model.L0501Result result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                    if (result.Table.Columns.Count == 0)
                    {
                        //検索ボタンを一度も押さずに
                        model.Query.MBR_UID = "DUMMY";
                        st.Search(model);
                        result.Table = model.Result.Table;
                    }
                    // 一行追加する。
                    DataRow newRow = result.Table.NewRow();
                    newRow[model.Result.ACTION_CD.Name] = L0501Model.ACTION_CD_CREATE;
                    result.Table.Rows.Add(newRow);
                    st.SaveGridInputValue(model, result.Table);
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    model.Result = result;
                    // 件数を待避
                    model.Query.RESULT_COUNT = model.Result.Table.Rows.Count;
                    // 検索条件のユーザIDを待避
                    model.Query.SEARCHED_USER_ID = model.Query.MBR_UID;
                    //現在のモデルを保持する。
                    Session.GetHistory().BackUp(model.ScreenId, model.Query);
                    // セッションに保存
                    Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        ///  削除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Delete(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0501Transaction st = new L0501Transaction(Dao);
                if (Session[SystemConst.SESSION_KEY.L0501_RESULT] != null)
                {
                    L0501Model.L0501Result result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                    //編集部の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, result.Table);
                    DataRow[] selectedRows = result.Table.Select("CHECKED='checked'");
                    //選択行を削除
                    foreach (DataRow row in selectedRows)
                    {
                        // 予算単位(オリジナル)がブランク以外の予算単位を削除対象コレクションに保持
                        if (row[result.ORIGINAL_BUDGET_UM.Name].ToString() != string.Empty)
                        {
                            result.REMOVE_BUDGET_UM.Add(
                                new Tuple<string, string, string, string>(
                                    row[result.ORIGINAL_USER_ID.Name].ToString(),
                                    row[result.ORIGINAL_BUDGET_UM.Name].ToString(),
                                    row[result.LOCK_DATE.Name].ToString(),
                                    row[result.LOCK_TIME.Name].ToString()
                                ));
                        }
                        row.Delete();
                    }
                    //削除結果をコミット
                    result.Table.AcceptChanges();
                    //ROWKEYとROWNUMとROWIDXを振り直す
                    for (int idxRow = 0; idxRow < result.Table.Rows.Count; idxRow++)
                    {
                        result.Table.Rows[idxRow][model.Result.ROWKEY.Name] = idxRow + 1;
                        result.Table.Rows[idxRow][model.Result.ROWNUM.Name] = idxRow + 1;
                        result.Table.Rows[idxRow][model.Result.ROWIDX.Name] = idxRow + 1;
                    }
                    //変更結果をコミット
                    result.Table.AcceptChanges();
                    //検索結果に反映
                    model.Result = result;
                    // 件数を待避
                    model.Query.RESULT_COUNT = model.Result.Table.Rows.Count == 0 ? result.REMOVE_BUDGET_UM.Count : model.Result.Table.Rows.Count;
                    // 検索条件のユーザIDを待避
                    model.Query.SEARCHED_USER_ID = model.Query.MBR_UID;
                    //現在のモデルを保持する。
                    Session.GetHistory().BackUp(model.ScreenId, model.Query);
                    // セッションに保存
                    Session[SystemConst.SESSION_KEY.L0501_RESULT] = model.Result;
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// ユーザID、ユーザ名称取得
        /// </summary>
        /// <param name="mbrCode">ユーザコード</param>
        /// <returns>ユーザID、ユーザ名</returns>
        public ActionResult GetUserName(string mbrCode)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0501Transaction st = new L0501Transaction(this.Dao);
            var user = st.GetUserName(mbrCode);
            return Json(new { id = user.Item1, name = user.Item2 });
        }

        /// <summary>
        /// 検索条件に必要なセッション情報をセット
        /// </summary>
        private void SetQuerySessionInfo(L0501Model model)
        {
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
        }

        /// <summary>
        /// 登録アクション
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Regist(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                if (Session[SystemConst.SESSION_KEY.L0501_RESULT] != null)
                {
                    model.Query.UPDATE_ID = Session.GetUser().UserUid;
                    L0501Transaction st = new L0501Transaction(Dao);
                    L0501Model.L0501Result result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                    DataTable dt = result.Table;
                    //編集部の入力内容をデータテーブルに保持
                    st.SaveGridInputValue(model, dt);
                    //編集部の内容をモデルに反映
                    model.Result = result;
                    //入力チェック
                    bool validResult = RegistValidation(model, st);
                    if (validResult)
                    {
                        string errorKey = string.Empty;
                        string errorKey2 = string.Empty;
                        //登録処理
                        int ret = st.Create(model, ref errorKey, ref errorKey2);
                        MessageModel msg = null;
                        if (ret == -1)
                        {
                            // 楽観的排他制御エラー
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                            ViewData.SetOnLoadMessage(msg);
                        }
                        else if (ret == -2)
                        {
                            // 一意制約エラー
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.W1131, string.Format("ユーザ名称：{0}, 予算単位：{1}", errorKey2, errorKey));
                            ViewData.SetOnLoadMessage(msg);
                        }
                        else
                        {
                            // 正常終了
                            msg = st.GetMessage(SystemConst.MESSAGE_ID.I0061, ret.ToString());
                            ViewData.SetOnLoadMessage(msg);
                            //正常終了時は再検索する。
                            return Search(model);
                        }
                    }
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 登録時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>
        ///   true: 入力チェックOK
        ///   false: 入力チェックエラー
        /// </returns>
        private bool RegistValidation(L0501Model model, L0501Transaction st)
        {
            //重複チェック用のディクショナリ
            Dictionary<string, object> keys = new Dictionary<string, object>();
            string itemFormat = "GridEdit[{0}].{1}";
            string budgetFormat = "(ユーザ名称 = {0}, 予算単位 = {1})";
            string itemName;
            StringBuilder appendMsg = null;
            for (int idxRow = 0; idxRow < model.Result.Table.Rows.Count; idxRow++)
            {
                string mbrUid = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.MBR_UID.Name]);
                string mbrCode = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.MBR_CODE.Name]);
                string mbrName = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.MBR_NAME.Name]);
                string budgetUm = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.BUDGET_UM.Name]);
                string begDate = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.EFFBEG_DATE.Name]);
                string endDate = StringUtil.ToStr(model.Result.Table.Rows[idxRow][model.Result.EFFEND_DATE.Name]);
                // ユーザ未入力チェック
                if (string.IsNullOrWhiteSpace(mbrCode))
                {
                    itemName = string.Format(itemFormat, idxRow, model.Result.MBR_CODE.Name);
                    appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "ユーザ名称");
                    break;
                }
                // 予算単位未入力チェック
                if (string.IsNullOrWhiteSpace(budgetUm))
                {
                    itemName = string.Format(itemFormat, idxRow, model.Result.BUDGET_UM.Name);
                    appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "予算単位");
                    break;
                }
                // 有効開始日未入力チェック
                itemName = string.Format(itemFormat, idxRow, model.Result.EFFBEG_DATE.Name);
                appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                if (string.IsNullOrWhiteSpace(begDate))
                {
                    SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "有効開始日");
                    break;
                }
                else if (!DateUtil.IsDateYMD(begDate))
                {
                    // 日付フォーマットかチェック
                    SetError(itemName, SystemConst.MESSAGE_ID.W1129, "有効開始日");
                    break;
                }
                // 有効終了日未入力チェック
                itemName = string.Format(itemFormat, idxRow, model.Result.EFFEND_DATE.Name);
                appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                if (string.IsNullOrWhiteSpace(endDate))
                {
                    SetError(itemName, SystemConst.MESSAGE_ID.W1104, appendMsg, "有効終了日");
                    break;
                }
                else if (!DateUtil.IsDateYMD(endDate))
                {
                    // 日付フォーマットかチェック
                    SetError(itemName, SystemConst.MESSAGE_ID.W1129, "有効終了日");
                    break;
                }
                // 予算単位　マスタ存在チェック
                string budgetName = this.GetBudgetName(budgetUm);
                if (string.IsNullOrWhiteSpace(budgetName))
                {
                    itemName = string.Format(itemFormat, idxRow, model.Result.BUDGET_UM.Name);
                    appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1103, appendMsg, "予算単位");
                    break;
                }
                // 日付大小チェック
                DateTime begConvertDate;
                DateTime endConvertDate;
                string beg = string.Empty;
                string end = string.Empty;
                if (DateTime.TryParse(begDate, out begConvertDate))
                    beg = begConvertDate.ToString("yyyyMMdd");
                if (DateTime.TryParse(endDate, out endConvertDate))
                    end = endConvertDate.ToString("yyyyMMdd");
                if (int.Parse(beg) > int.Parse(end))
                {
                    itemName = string.Format(itemFormat, idxRow, model.Result.EFFBEG_DATE.Name);
                    appendMsg = new StringBuilder(string.Format("({0}行目)", idxRow + 1));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1130, appendMsg, "有効開始日", "有効終了日");
                    break;
                }
                //重複行チェック
                if (keys.ContainsKey(mbrCode + budgetUm))
                {
                    itemName = string.Format(itemFormat, idxRow, model.Result.BUDGET_UM.Name);
                    appendMsg = new StringBuilder(string.Format(budgetFormat, mbrName, budgetUm));
                    SetError(itemName, SystemConst.MESSAGE_ID.W1136, appendMsg, "ユーザ名称、予算単位");
                    break;
                }
                //重複キーチェックを保持する。
                keys.Add(mbrCode + budgetUm, idxRow);
            }
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                return false;
            }
            return true;
        }

        /// <summary>
        /// 予算単位名を取得する。
        /// </summary>
        /// <param name="budget"></param>
        /// <returns></returns>
        private string GetBudgetName(string budget)
        {
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            L0501Transaction st = new L0501Transaction(this.Dao);
            var bName = st.GetBudgetName(batModel.CurrentYear, budget);
            return bName;
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0501Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0501Transaction st = new L0501Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0501);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0501_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0501Model.L0501Result();
                    else
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0501Model.L0501Result)Session[SystemConst.SESSION_KEY.L0501_RESULT];
                    return View("Index", model);
                }
                model.Query = (L0501Model.L0501Query)Session.GetHistory().Recovery(model.ScreenId);
                st.Search(model);
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0501).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        #endregion

    }
}