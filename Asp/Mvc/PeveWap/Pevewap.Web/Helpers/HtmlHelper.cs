using Pevewap.Core.Models;
using Pevewap.Core.Util;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq.Expressions;
using System.Web;
using System.Web.Mvc;
using System.Web.Mvc.Html;
using System.Web.Script.Serialization;

namespace Pevewap.Web.Helpers
{
    /// <summary>
    /// HTML描画ヘルパー
    /// </summary>
    public static class HtmlFormHelper
    {

        #region クラス

        public static class Width
        {

            public static readonly int NONE = -1;

            public static readonly int SHORT = 80;

            public static readonly int DEFAULT = 160;

            public static readonly int LONG = 240;

            public static readonly int YEAR = 80;

        }

        /// <summary>
        /// 数値入力の種類
        /// </summary>
        public static class NumericKind
        {

            /// <summary>
            /// 数値
            /// </summary>
            public const string NUMERIC = "numeric";

            /// <summary>
            /// 整数
            /// </summary>
            public const string INTEGER = "integer";

            /// <summary>
            /// 正の数値
            /// </summary>
            public const string POSITIVE = "positive";

            /// <summary>
            /// 正の整数
            /// </summary>
            public const string POSITIVE_INTEGER = "positive-integer";

        }

        /// <summary>
        /// 必須入力の種類
        /// </summary>
        public static class RequireKind
        {

            /// <summary>
            /// 任意入力（初期値）
            /// </summary>
            public const string ANY = "any";

            /// <summary>
            /// 必須入力
            /// </summary>
            public const string REQUIRE = "require";

            /// <summary>
            /// 必須入力（強調）
            /// </summary>
            public const string REQUIRE_ACCENT = "require_accent";

        }

        #endregion

        #region メソッド

        /// <summary>
        /// Pevewap用テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width">サイズ</param>
        /// <param name="maxlength">入力可能文字数</param>
        /// <param name="requireKind">必須かどうか<br/>
        /// RequireKind.ANY：任意入力
        /// RequireKind.REQUIRE：必須入力
        /// RequireKind.REQUIRE_ACCENT：必須入力（強調）
        /// </param>
        /// <param name="style">スタイル<br/>
        /// <param name="format">初期値</param>
        /// <param name="listid">AutocompleteのリストID</param>
        /// <param name="numericKind">数値入力の種類<br/>
        /// "numeric":数値
        /// "integer":整数
        /// "positive-numeric":正の数値
        /// "positive-integer":正の整数
        /// </param>
        /// <param name="readOnly"></param>
        /// <returns></returns>
        public static IHtmlString TextBoxGeneralFor<TModel, TValue>(this HtmlHelper<TModel> helper, Expression<Func<TModel, TValue>> expression, int width, int maxlength, string requireKind = RequireKind.ANY, string style = null, string format = null, string listid = null, string numericKind = null, bool readOnly = false)
        {
            // TODO: StringBuilderを使った方法に見直し
            string autocomplete = (listid == null ? "off" : "on");
            string classValue = string.Empty;
            string vStyle = string.Empty;
            vStyle = "width:" + width + "px;";
            if (style != null) vStyle += style;
            if (readOnly)
                classValue = "theme-readonly";
            else if (requireKind == RequireKind.ANY)
                classValue += (listid == null ? " theme-default" : " theme-default-auto");
            else if (requireKind == RequireKind.REQUIRE)
                classValue += (listid == null ? "theme-require" : "theme-require-auto");
            else if (requireKind == RequireKind.REQUIRE_ACCENT)
                classValue += (listid == null ? "theme-require-accent" : "theme-require-auto-accent");
            if (numericKind != null)
            {
                classValue += " " + numericKind + " antirc";
                if (style == null)
                    style = "text-align: right; ";
            }
            if (readOnly)
                return helper.TextBoxFor(expression, new { @class = classValue, @format = format, @maxlength = maxlength, @autocomplete = autocomplete, @list = listid, @style = vStyle, @readOnly = "readOnly" });
            else
                return helper.TextBoxFor(expression, new { @class = classValue, @format = format, @maxlength = maxlength, @autocomplete = autocomplete, @list = listid, @style = vStyle });
        }

        /// <summary>
        /// 標準テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width">幅</param>
        /// <param name="listid">AutocompleteのリストID</param>
        /// <param name="numericKind">数値入力の種類<br/>
        /// "numeric":数値
        /// "integer":整数
        /// "positive-numeric":正の数値
        /// "positive-integer":正の整数
        /// </param>
        /// <param name="style"></param>
        /// <returns></returns>
        public static IHtmlString TextBoxDefaultFor<TModel, TValue>(this HtmlHelper<TModel> helper, Expression<Func<TModel, TValue>> expression, int width = 0, string listid = null, string numericKind = null, string style = null)
        {
            // TODO: StringBuilderを使った方法に見直し
            style = (width < 1) ? style : (style + "width:" + width + "px;");
            string autocomplete = (listid == null ? "off" : "on");
            string classValue = (listid == null ? "theme-default" : "theme-default-auto");
            if (numericKind != null) classValue += " " + numericKind + " antirc";
            return helper.TextBoxFor(expression, new { @class = classValue, @style = style, @autocomplete = autocomplete, @list = listid });
        }

        /// <summary>
        /// 必須項目テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width"></param>
        /// <param name="style"></param>
        /// <param name="listid">AutocompleteのリストID</param>
        /// <param name="numericKind">数値入力の種類<br/>
        /// "numeric":数値
        /// "integer":整数
        /// "positive-numeric":正の数値
        /// "positive-integer":正の整数
        /// </param>
        /// <returns></returns>
        public static IHtmlString TextBoxRequireFor<TModel, TValue>(this HtmlHelper<TModel> helper, Expression<Func<TModel, TValue>> expression, int width = 0, string style = null, string listid = null, string numericKind = null)
        {
            // TODO: StringBuilderを使った方法に見直し
            style = (width < 1) ? style : style + ("width:" + width + "px;");
            string autocomplete = (listid == null ? "off" : "on");
            string classValue = (listid == null ? "theme-require" : "theme-require-auto");
            if (numericKind != null) classValue += " " + numericKind + " antirc";
            return helper.TextBoxFor(expression, new { @class = classValue, @style = style, @autocomplete = autocomplete, @list = listid });
        }

        /// <summary>
        /// 表示項目テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width"></param>
        /// <returns></returns>
        public static IHtmlString TextBoxReadOnlyFor<TModel, TValue>(this HtmlHelper<TModel> helper, Expression<Func<TModel, TValue>> expression, int width = 0, string style = null, string format = null)
        {
            // TODO: StringBuilderを使った方法に見直し
            string vStyle = string.Empty;
            if (style != null) vStyle = style + ";";
            vStyle += (width < 1) ? string.Empty : ("width:" + width + "px");
            return helper.TextBoxFor(expression, format, new { @class = "theme-readonly", @style = vStyle, readOnly = "readOnly" });
        }

        /// <summary>
        /// 標準ドロップダウンリストを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width"></param>
        /// <returns></returns>
        public static IHtmlString DropDownListDefaultFor<TModel, TValue>(this HtmlHelper<TModel> helper, Expression<Func<TModel, TValue>> expression, List<SelectListItem> items, int width = 0, string id = null)
        {
            string style = (width < 1) ? string.Empty : ("width:" + width + "px");
            if (string.IsNullOrEmpty(id))
                return helper.DropDownListFor(expression, items, new { @class = "theme-default", @style = style });
            else
                return helper.DropDownListFor(expression, items, new { @class = "theme-default", @style = style, @id = id });
        }

        /// <summary>
        /// 名前変換用テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="width"></param>
        /// <returns></returns>
        public static IHtmlString NameBox(this HtmlHelper helper, string id, List<SelectListItem> list, int width)
        {
            // TODO: StringBuilderを使った方法に見直し
            var map = new Dictionary<string, string>();
            foreach (var item in list) map.Add(item.Value, item.Text);
            JavaScriptSerializer jss = new JavaScriptSerializer();
            var attr = "type='text' class='theme-readonly wap-bind-namebox' readOnly = 'readOnly'";
            attr += " style='width:" + width + "px'";
            attr += " data-target = '" + id + "'";
            attr += " data-map = '" + jss.Serialize(map) + "'";
            return MvcHtmlString.Create("<input " + attr + " />");
        }

        /// <summary>
        /// Autocomplete付テキストボックスを作成
        /// </summary>
        /// <typeparam name="TModel"></typeparam>
        /// <typeparam name="TValue"></typeparam>
        /// <param name="helper"></param>
        /// <param name="expression"></param>
        /// <param name="list"></param>
        /// <param name="width"></param>
        /// <returns></returns>
        public static IHtmlString TextBoxAutocompleteFor(this HtmlHelper helper, string id, List<SelectListItem> list, string listid, List<SelectListItem> textList, int width = 0)
        {
            // TODO: StringBuilderを使った方法に見直し
            var textbox = "<input type='text'";
            textbox += " id='" + id + "'";
            textbox += " class='theme-default'";
            textbox += " style='width:" + width + "px'";
            textbox += " autocomplete='on'";
            textbox += " list='" + listid + "' />";
            var datalist = "<datalist id='" + listid + "'>";
            for (int idx = 0; idx < list.Count; idx++)
                datalist += "<option value='" + list[idx].Value + "'>" + textList[idx].Text + "</option>";
            datalist += "</datalist>";
            return MvcHtmlString.Create(textbox + datalist);
        }

        public static IHtmlString DataListFor(this HtmlHelper helper, string id, List<SelectListItem> valueList, List<SelectListItem> textList)
        {
            // TODO: StringBuilderを使った方法に見直し
            var datalist = "<datalist id='" + id + "'>";
            for (int idx = 0; idx < valueList.Count; idx++)
                datalist += "<option value='" + valueList[idx].Text + "'>" + textList[idx].Text + "</option>";
            datalist += "</datalist>";
            return MvcHtmlString.Create(datalist);
        }

        /// <summary>
        /// ボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="id"></param>
        /// <param name="title"></param>
        /// <param name="theme"></param>
        /// <param name="disabled"></param>
        /// <returns></returns>
        public static IHtmlString Button(this HtmlHelper helper, string id, string title, string theme, Boolean disabled = false)
        {
            ButtonModel model = new ButtonModel() { Id = id, Disabled = disabled, Title = title };
            model.CssClass.Theme = theme;
            return Button(helper, model);
        }

        /// <summary>
        /// ボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="model"></param>
        /// <returns></returns>
        public static IHtmlString Button(this HtmlHelper helper, ButtonModel model)
        {
            var html = new TagBuilder("button");
            html.Attributes["type"] = "button";
            html = CreateButton(html, model);
            return MvcHtmlString.Create(html.ToString());
        }

        /// <summary>
        /// クエリ用ボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="id"></param>
        /// <param name="title"></param>
        /// <param name="disabled"></param>
        /// <returns></returns>
        public static IHtmlString ButtonQuery(this HtmlHelper helper, string id, string title, Boolean disabled = false)
        {
            ButtonModel model = new ButtonModel() { Id = id, Disabled = disabled, Title = title };
            model.CssClass.Theme = "button-size-query button-theme-query";
            return Button(helper, model);
        }

        /// <summary>
        /// 子画面遷移用ボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="id"></param>
        /// <param name="disabled"></param>
        /// <returns></returns>
        public static IHtmlString ButtonOpenWin(this HtmlHelper helper, string id, Boolean disabled = false)
        {
            ButtonModel model = new ButtonModel() { Id = id, Disabled = disabled };
            model.CssClass.Theme = "button-size-openwin button-theme-default";
            return Button(helper, model);
        }

        /// <summary>
        /// メニューボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="item"></param>
        /// <returns></returns>
        public static IHtmlString ButtonMenu(this HtmlHelper helper, ScreenMenuModel.ScreenMenuItem item, bool idVisible = true)
        {
            ButtonModel model = new ButtonModel() { Disabled = !item.Permission };
            model.CssClass.Theme = "button-size-menu button-theme-menu";
            if (string.IsNullOrEmpty(item.ScreenId))
                model.Title = "利用不可";
            else
            {
                if (idVisible)
                    model.Title = item.Title + "[" + item.ScreenId + "]";
                else
                    model.Title = item.Title;
                model.Data["screenid"] = item.ScreenId;
            }
            return Button(helper, model);
        }

        private static TagBuilder CreateButton(TagBuilder html, ButtonModel model)
        {
            //ボタンベースCSSクラスの設定
            html.AddCssClass("button-base");
            //外観CSSクラスの設定
            if (String.IsNullOrEmpty(model.CssClass.Theme))
                html.AddCssClass("button-size-default button-theme-default");
            else
                html.AddCssClass(model.CssClass.Theme);
            //非活性CSSクラスと要素の設定
            if (model.Disabled)
            {
                html.AddCssClass("button-theme-disabled");
                html.Attributes["disabled"] = "disabled";
            }
            //任意のCSSクラスを設定
            if (!String.IsNullOrEmpty(model.CssClass.Option))
                html.AddCssClass(model.CssClass.Option);
            //データの設定
            foreach (var data in model.Data)
                html.Attributes["data-" + data.Key] = data.Value;
            //IDの設定
            if (!String.IsNullOrEmpty(model.Id))
                html.Attributes["id"] = model.Id;
            //固定幅の設定
            if (model.FixedWidth > 0)
                html.Attributes["style"] = "width:" + model.FixedWidth + "px";
            //ボタン名称の設定
            html.SetInnerText(model.Title);
            return html;
        }

        /// <summary>
        /// メニューボタン作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="item"></param>
        /// <returns></returns>
        public static IHtmlString Column(this HtmlHelper helper, ResultColumn column, string title = null, string align = null, int width = -1)
        {
            var cell = new TagBuilder("div");
            cell.AddCssClass("list-column wap-bind-grid");
            //幅の設定（引数＞カラム設定値）
            if (width == -1) width = column.Width;
            if (width > 0) cell.Attributes["style"] = "width:" + width + "px";
            //配置場所の設定（引数＞カラム設定値）
            if (string.IsNullOrEmpty(align)) align = column.Align;
            if (string.IsNullOrEmpty(align)) align = "left";
            cell.Attributes["data-align"] = align;
            //カラム名の設定
            cell.Attributes["data-name"] = column.Name;
            //表示・非表示の設定
            if (!column.Visible) cell.Attributes["data-delete"] = "delete";
            string inline = string.Empty;
            //タイトル
            if (title == null) title = column.Title ?? string.Empty;
            inline += title.ToString();
            //アイコン
            var icon = new TagBuilder("span");
            switch (column.SortIcon)
            {
                case "asc":
                    icon.AddCssClass("icon-sort-base icon-sort-theme-up");
                    inline += icon.ToString();
                    break;
                case "desc":
                    icon.AddCssClass("icon-sort-base icon-sort-theme-down");
                    inline += icon.ToString();
                    break;
            }
            //ソートボタン
            if (!string.IsNullOrEmpty(column.SorkKey))
            {
                var button = new TagBuilder("button");
                button.Attributes["type"] = "button";
                button.AddCssClass("sort-button wap-bind-sortbtn");
                button.Attributes["data-sortkey"] = column.SorkKey;
                inline += button.ToString();
            }
            cell.InnerHtml = inline;
            return MvcHtmlString.Create(cell.ToString());
        }

        /// <summary>
        /// グリッド　選択チェック　作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="name"></param>
        /// <param name="row"></param>
        /// <returns></returns>
        public static IHtmlString RowCheckBox(this HtmlHelper helper, string name, DataRow row)
        {
            var currentKey = ViewUtil.RowToString(row, "ROWKEY");
            var chk = ViewUtil.RowToString(row, "CHECKED");
            return RowCheckBox(helper, name, currentKey, chk);
        }

        /// <summary>
        /// グリッド　選択チェック　作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="name"></param>
        /// <param name="currentKey"></param>
        /// <param name="chk"></param>
        /// <returns></returns>
        public static IHtmlString RowCheckBox(this HtmlHelper helper, string name, string currentKey, string chk = "")
        {
            var checkbox = new TagBuilder("input");
            checkbox.Attributes["type"] = "checkbox";
            if (chk == "checked") checkbox.Attributes["checked"] = "checked";
            checkbox.Attributes["name"] = name;
            checkbox.Attributes["value"] = currentKey;
            return MvcHtmlString.Create(checkbox.ToString());
        }

        /// <summary>
        /// グリッド　行キー(非表示)　作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="name"></param>
        /// <param name="row"></param>
        /// <returns></returns>
        public static IHtmlString RowKey(this HtmlHelper helper, string name, DataRow row)
        {
            var rownumString = ViewUtil.RowToString(row, "ROWNUM", "");
            int rownum = 0;
            if (string.IsNullOrEmpty(rownumString))
                return MvcHtmlString.Create("");
            else if (int.TryParse(rownumString, out rownum))
                rownum--;
            var rowkey = new TagBuilder("input");
            rowkey.Attributes["type"] = "hidden";
            rowkey.Attributes["name"] = string.Format("GridEdit[{0}].{1}", rownum, name);
            rowkey.Attributes["value"] = row[name].ToString();
            return MvcHtmlString.Create(rowkey.ToString());
        }

        /// <summary>
        /// グリッド　セル　作成
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="column"></param>
        /// <param name="row"></param>
        /// <returns></returns>
        public static IHtmlString RowCell(this HtmlHelper helper, ResultColumn column, DataRow row)
        {
            string value = ViewUtil.RowToString(row, column);
            if (!string.IsNullOrEmpty(column.LinkKey))
            {
                //リンク
                var link = new TagBuilder("a");
                link.Attributes["href"] = "#" + column.LinkKey;
                link.Attributes["value"] = ViewUtil.RowToString(row, column.LinkKey);
                link.AddCssClass("list-cell-link");
                link.AddCssClass("wap-bind-gridlink");
                link.SetInnerText(value);
                return MvcHtmlString.Create(link.ToString());
            }
            else
            {
                if (column.CanEdit || column.ReadOnly)
                {
                    //行番号を配列添え字に変換する。
                    var rownumString = ViewUtil.RowToString(row, "ROWNUM", "");
                    int rownum = 0;
                    if (!string.IsNullOrEmpty(rownumString) && int.TryParse(rownumString, out rownum))
                        rownum--;
                    //入力可能テキスト
                    var input = new TagBuilder("input");
                    input.Attributes["id"] = string.Format("GridEdit[{0}]_{1}", rownum, column.Name);
                    input.Attributes["name"] = string.Format("GridEdit[{0}].{1}", rownum, column.Name);
                    input.Attributes["type"] = "text";
                    switch (column.Type)
                    {
                        case ResultColumn.TYPE.TEXT:
                        case ResultColumn.TYPE.YEAR_MONTH:
                        case ResultColumn.TYPE.YEAR_MONTH_DAY:
                            input.Attributes["type"] = "text";
                            break;
                        case ResultColumn.TYPE.CURRENCY:
                            input.Attributes["type"] = "number";
                            input.AddCssClass("currency");
                            break;
                        default:
                            input.Attributes["type"] = "text";
                            break;
                    }
                    input.Attributes["value"] = value;
                    input.Attributes["style"] = "text-align: " + column.Align + ";";
                    if (column.ReadOnly)
                    {
                        input.Attributes["readonly"] = "readonly";
                        input.Attributes["style"] += "background-color: transparent;";
                        input.Attributes["style"] += "border: none;";
                    }
                    else
                        input.Attributes["style"] += "border: 1px solid;";
                    if (column.Width > 0)
                        input.Attributes["style"] += "width:" + column.Width + "px;";
                    input.AddCssClass("theme-default");
                    input.AddCssClass("wap-bind-input");
                    return MvcHtmlString.Create(input.ToString());
                }
                else
                {
                    switch (column.Type)
                    {
                        case ResultColumn.TYPE.BUTTON:
                            //ボタンセル
                            return RowButtonOpenWin(helper, column, row);
                        case ResultColumn.TYPE.CHECKBOX:
                            //行番号を配列添え字に変換する。
                            var rownumString = ViewUtil.RowToString(row, "ROWNUM", "");
                            int rownum = 0;
                            if (!string.IsNullOrEmpty(rownumString) && int.TryParse(rownumString, out rownum))
                                rownum--;
                            // チェックボックス
                            var input = new TagBuilder("input");
                            input.Attributes["id"] = string.Format("GridEdit[{0}]_{1}", rownum, column.Name);
                            input.Attributes["name"] = string.Format("GridEdit[{0}].{1}", rownum, column.Name);
                            input.Attributes["type"] = "checkbox";
                            input.Attributes["value"] = value;
                            if (value == "1")
                                input.Attributes["checked"] = "checked";
                            return MvcHtmlString.Create(input.ToString());
                        default:
                            var span = new TagBuilder("span");
                            span.SetInnerText(value);
                            return MvcHtmlString.Create(span.ToString());
                    }
                }
            }
        }

        /// <summary>
        /// ボタンセル
        /// </summary>
        /// <param name="helper"></param>
        /// <param name="column"></param>
        /// <param name="row"></param>
        /// <returns></returns>
        public static IHtmlString RowButtonOpenWin(this HtmlHelper helper, ResultColumn column, DataRow row)
        {
            //行番号を配列添え字に変換する。
            var rownumString = ViewUtil.RowToString(row, "ROWNUM", string.Empty);
            int rownum = 0;
            if (!string.IsNullOrEmpty(rownumString) && int.TryParse(rownumString, out rownum))
                rownum--;
            //ボタンモデルを作成する。
            ButtonModel model = new ButtonModel();
            model.Id = string.Format("GridEdit[{0}]_{1}", rownum, column.Name);
            string target = column.Name.Replace("_BUTTON", "");
            model.Data.Add("target", string.Format("GridEdit[{0}]_{1}", rownum, target));
            string targetValue = string.Empty;
            if (row.Table.Columns.Contains(target) && row[target] != null)
                targetValue = row[target].ToString();
            model.Data.Add("value", targetValue);
            if (row.Table.Columns.Contains("DISABLED"))
            {
                if (row["DISABLED"] != null)
                    model.Disabled = row["DISABLED"].ToString() == "0" ? true : false;
                else
                    model.Disabled = false;
            }
            model.CssClass.Theme = "button-size-openwin button-theme-default " + column.Name;
            return Button(helper, model);
        }

        #endregion

    }
}