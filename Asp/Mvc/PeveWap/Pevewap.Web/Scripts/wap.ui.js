// wap.ui.js

; (function (wap) {

    var ID_CURRENT_PAGE = "Query_CurrentPage";

    wap.ui = {};
 

    wap.ui.actionNames = {};

    wap.ui.actionNames.Search = "Search";

    wap.ui.actionNames.SearchCheck = "SearchCheck";

    wap.ui.actionNames.Download = "Download";

    wap.ui.actionNames.Back = "Back";

    /**
     *
     * リクエスト送信関連
     *
     * ------------------------------------------------------------------------------------------------ */


    ///
    /// 検索
    ///
    wap.ui.search = function (index, check) {

        check = check || false;
        index = index || 1;
        $("#" + ID_CURRENT_PAGE).val(index);

        if (check) {

            var data = $("form").first().serialize();
            var route = privateMethod.buildRoute(null, wap.ui.actionNames.SearchCheck );
   
            $.post(route, data).done(function (response) {
           

　
            　
                if (!response.result == null  || !response.count == null ) {
                    alert("通信エラーが発生しました。");
                    return;
                }

                if (response.result == "over") {
                    var message = "検索結果が" + response.count + "を超えています。<br>条件を追加して絞り込むことをお勧めします<br>それでも検索を実行しますか？";

                    wap.ui.confirm("確認", message, "Q", function (res) {

                        if (res) {
                            wap.ui.call(wap.ui.actionNames.Search);
                        }
                    });
                } else if (response.result == "success") {

                    wap.ui.call(wap.ui.actionNames.Search);
                } else {
                    // エラー
                    wap.ui.alert("エラー", response.error, "E");
                }

            }).error(function(){
                alert("通信エラーが発生しました。");
            });

        } else {
            wap.ui.call(wap.ui.actionNames.Search);
        }

    }

    ///
    /// 同一画面にアクションリクエストを送信
    ///
    wap.ui.call = function (action, query) {
        wap.ui.submit(wap.header.screenId, action, query);
    }

    ///
    /// 同一画面にダウンロードリクエストを送信
    ///
    wap.ui.download = function (query) {


        wap.ui.submit(wap.header.screenId, wap.ui.actionNames.Download, query);

        //ファイルダウンロード完了の場合もインジケータを消す
        function checkReadystate() {

            if (document.readyState == "complete") {
                wap.ui.indicator(false);
            } else {
                setTimeout(checkReadystate, 150);
            }
        }
        checkReadystate();
    }


    ///
    /// 前の画面または指定の画面に戻る
    ///
    wap.ui.back = function (index) {
        if (index !== 0) {
            index = index || "";
        }
        $("#History_BackIndex").val(index);
        wap.ui.call(wap.ui.actionNames.Back);
    }


    ///
    /// 別画面にアクションリクエストを送信
    ///
    wap.ui.submit = function (controller, action, query) {

        // インジケータを　表示
        wap.ui.indicator(true);
        document.forms[0].target = "_self";
        var route = privateMethod.buildRoute(controller, action, query);
        document.forms[0].action = route;
        document.forms[0].submit();


    }

    ///
    /// アクションURL取得
    ///
    wap.ui.getActionUrl = function (action) {
        return privateMethod.buildRoute(null, action, null);
    }

    ///
    /// イメージファイルURL取得
    ///
    wap.ui.getImageUrl = function (imageFile) {
        return wap.header.appRoot + '/Content/Images/' + imageFile;
    }

    /**
     *
     * 画面マスク　表示／非表示
     *
     * ------------------------------------------------------------------------------------------------ */

    wap.ui.indicator = function (visible) {
        if (visible) {
            privateMethod.showIndicator();
        } else {
            privateMethod.hideIndicator();
        }
    }


    /**
     *
     * 名称変換　同期処理
     *
     * ------------------------------------------------------------------------------------------------ */
    wap.ui.syncNameBox = function (namebox) {

        var target = $(namebox).data("target");
        var map = $(namebox).data("map");

        if (target && !map) {
            //console.error("wap.ui.syncNameBox : target または map が未設定です。")
            return false;
        }

        if ($("#" + target).length == 0) {
            //console.error("wap.ui.syncNameBox : target : " + target + " が見つかりません。");
            return false;
        }

        var key = $("#" + target).val();
        var name = map[key] || "";
        //変更があった場合、値を更新
        if ($(namebox).val() != name) {
            $(namebox).val(name);
        }
        return true;

    }

    /**
     *
     * ポップアップメニュー
     *
     * ------------------------------------------------------------------------------------------------ */

    $(document).mousedown(function (event) { 

        $(".popupmenu-container").each(function(){
            if (!$.contains(this, event.target)) { 

                $(this).hide();
            }
        });
    });


    wap.ui.showPopupMenu = function (button, menuId) {

        $(".popupmenu-container").hide();
        var offset = $(button).offset();
        var bottom = offset.top + $(button).outerHeight();

        var $popup = $("#" + menuId).css({ "left": offset.left + "px", "top": bottom + "px" }).fadeIn("fast");

    }



    /**
    * 子画面をモーダル表示する
    *
    * ------------------------------------------------------------------------------------------------
    */
    wap.ui.showModalDialog = function (controller, action, parameter) {

        var route = privateMethod.buildRoute(controller, action, parameter);
        var result = showModalDialog(route, window, "dialogWidth:1000px;dialogHeight:620px");
        return result;
    }

    wap.ui.showInnerDialg = function (controller, action, parameter, callback) {

        var route = privateMethod.buildRoute(controller, action, parameter);
        var closed = false;
        $('#dialog').dialog({
            open: function () {
                $(this).load(route);
            },
            buttons: {
                '閉じる': function () {
                    if (callback) callback(true);
                    closed = true;
                    $('#dialog').dialog("close");
                }
            },
            "close": function () {
                if (!closed) {
                    if (callback) callback(false);
                }
            },
            modal: true,
            resizable: false,
            width: 800,
            height: 600
        });
    }

    /**
    * モーダル表示した画面を閉じ、戻り値を返す
    *
    * ------------------------------------------------------------------------------------------------
    */
    wap.ui.closeModalDialog = function (result) {

        window.returnValue = result;
        window.close();
    }


    /**
     * ダイアログメッセージ
     *
     * -----------------------------------------------------------------------------------------------*/
    wap.ui.alert = function (title, message, icon, callback) {


        icon = icon || "I";
        callback = callback || function () { };


        var closed = false;
        var options = {
            "buttons": {
                "OK": function () {
                    if (callback) callback(true);
                    closed = true;
                    $('#dialog').dialog("close");
                },
            },
            "close": function () {
                if (!closed) {
                    if (callback) callback(false);
                }
            }
        };

        dialog(title, message, icon, options);
    }

    wap.ui.confirm = function (title, message, icon, callback) {

        icon = icon || "I";
        callback = callback || function () { };

        var closed = false;
        var options = {
            "buttons": {
                "はい": function () {
                    callback(true);
                    closed = true;
                    $('#dialog').dialog("close");
                },
                "いいえ": function () {
                    callback(false);
                    closed = true;
                    $('#dialog').dialog("close");
                }
            },
            "close": function () {
                if (!closed) {
                    callback(false);
                }

            }
        };

        dialog(title, message, icon, options);


    }

    wap.ui.alertAndClose = function (title, message, icon, callback) {

        icon = icon || "I";
        callback = callback || function () { };

        var closed = false;
        var options = {
            "buttons": {
                "OK": function () {
                    callback(true);
                    closed = true;
                    $('#dialog').dialog("close");
                }
            },
            "close": function () {
                if (!closed) {
                    callback(true);
                }

            }
        };

        dialog(title, message, icon, options);
    }

    wap.ui.getConfirmMessage = function (target, message) {
        target = target || "登録";
        message = message || "を行います。よろしいですか？";
        return target + message;
    }

    var dialog = function (title, message, icon, options) {

        $('#dialog_icon').attr("class", "theme-dialog-" + icon);
        $('#dialog_message').html(message);

        options = $.extend({
            modal: true,
            resizable: false,
            //draggable : false ,
            width: 450,
            create: function () {
                $(".ui-dialog-buttonset").css({ "float": "none", "text-align": "center" });
            },
            "title": title
        }, options);

        $('#dialog').dialog(options);

    }

    ///
    /// 拡張子の取得
    ///
    wap.ui.getExtension = function (fileName) {
        var ret;
        if (!fileName) {
            return ret;
        }
        var fileTypes = fileName.split(".");
        var len = fileTypes.length;
        if (len === 0) {
            return ret;
        }
        ret = fileTypes[len - 1];
        return ret;
    }

    /**
     * jQuery拡張メソッド
     *
     * -----------------------------------------------------------------------------------------------*/
    ///
    /// 最大長制限（文字数）
    ///
    jQuery.fn.maxLength = function (max) {
        this.each(function () {
            var type = this.tagName.toLowerCase();
            var inputType = this.type ? this.type.toLowerCase() : null;
            if (type == "input" && inputType == "text" || inputType == "password") {
                this.maxLength = max;
            }
            else if (type == "textarea") {
                this.onkeypress = function (e) {
                    var ob = e || event;
                    var keyCode = ob.keyCode;
                    var hasSelection = document.selection ? document.selection.createRange().text.length > 0 : this.selectionStart != this.selectionEnd;
                    return !(this.value.length >= max && (keyCode > 50 || keyCode == 32 || keyCode == 0 || keyCode == 13) && !ob.ctrlKey && !ob.altKey && !hasSelection);
                };
                this.onkeyup = function () {
                    if (this.value.length > max) {
                        this.value = this.value.substring(0, max);
                    }
                };
            }
        });
    };

    ///
    /// 入力値の置換（特殊文字は入力させない）
    ///
    wap.ui.replaceInput = function (before) {
        var after = before;
        var ptn = /[<>""'&]/g;

        if (before != "") {
            after = before.replace(ptn, "");
        }
        return after;
    }

    /**
    * プライベートメソッド
    *
    * ------------------------------------------------------------------------------------------------
    */
    var privateMethod = {}


    privateMethod.showIndicator = function () {

        var msg;

        msg = '<div id="indicator"><img id="indicator-img" class="indicator-img"  src="' + wap.header.appRoot + '/Content/Images/indicator.gif"/><img id="indicator-msg" class="indicator-msg" src="' + wap.header.appRoot + '/Content/Images/indicator_msg.gif"/></div>';

        $.blockUI({
            message: msg,
            fadeIn: 0,
            fadeOut: 0,
            showOverlay: true,
            centerY: false,
            css: {
                width: '104px',
                height: '86px',
                top: '40%',
                left: '45%',
                border: 'none',
                padding: '5px',
                backgroundColor: 'Transparent',
                '-webkit-border-radius': '10px',
                '-moz-border-radius': '10px',
                opacity: 0.6,
                color: '#fff'
            },
            overlayCSS: {
                /*            backgroundColor: 'Transparent'*/
                backgroundColor: '#F5F5F5'
            }
        });

        setTimeout("$('#indicator-img').attr('src', '" + wap.header.appRoot + "/Content/Images/indicator.gif'); $('#indicator-msg').attr('src', '" + wap.header.appRoot + "/Content/Images/indicator_msg.gif');", 100);


    }

    privateMethod.hideIndicator = function () {
        $.unblockUI({
            fadeIn: 0,
            fadeOut: 0
        });
    }


    privateMethod.buildRoute = function (controller, action, query) {

        var route = wap.header.appRoot;

        if (controller == null) {
            route += "/" + wap.header.screenId;
        } else {
            route += "/" + controller;
        }

        if (action != null) {
            route += "/" + action;
        }

        if (query != null) {
            route += "?" + query;
        }

        return route;
    }

})(wap || (wap = {}));




