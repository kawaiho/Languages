// wap.ui.js

; (function (wap) {


    wap.bind = {};

    /**
     *
     * 初期化処理 (画面から個別に呼び出す)
    * ---------------------------------------------------------------------------*/
    wap.bind.initialize = function (hook) {

        //DOM制御可能時のイベント
        $(function () {

            //各画面に通知
            //console.debug("wap.init　初期化・・・");
  
            //IDのユニークチェック
            var idMap = {};
            $("*").each(function () {

                var id = $(this).attr("id");
                if (idMap[id] == null) {
                    idMap[id] = id;
                } else {
                    //console.error("wap.bind.initialize : IDが重複しています[" + id + "]");
                }
            });


            wap.bind.initLayout();
            hook();

            //console.debug("wap.init　初期化完了");

        });

        //全ての初期処理がすべて完了時のイベント
        $(window).load(function () {
            //wap.ui.indicator(false);


            //メッセージを表示
            if (wap.header.message && wap.header.message.TEXT) {

                wap.ui.alert("", wap.header.message.TEXT); // TODO タイトルは？

            }
        });


    }

    wap.bind.initLayout = function () { };


    /**
     *
     * ページングボタン初期化
     * ---------------------------------------------------------------------------*/
    wap.bind.pagerbtn = function () {

        $(".wap-bind-pagerbtn").click(function (e) {
            e.preventDefault();
            var index = $(this).data("index");
            wap.ui.search(index);
        });

    }


    /**
     *
     * ソートボタン　初期化
     * ---------------------------------------------------------------------------*/
    wap.bind.sortbtn = function () {
        
        $(".wap-bind-sortbtn").click(function (e) {
            e.preventDefault();

            var sortkey = $(this).data("sortkey");
            wap.ui.showPopupMenu(this, "PopupMenu_Sort");

            //ソートキーを設定
            $("#PopupMenu_Sort").find("a").data("sortkey", sortkey );
        });



    }


    /**
     *
     * 名前変換テキストボックス初期化
     * ---------------------------------------------------------------------------*/

    wap.bind.namebox = function () {

        $(".wap-bind-namebox").each(function () {

            //即座に同期後、定期的に同期
            var _this = this;
            if (wap.ui.syncNameBox(_this)) {
                setInterval(function () {
                    wap.ui.syncNameBox(_this);
                }, 150);
            }
        });
    }


    /**
     *
     * グリッド非表示列の削除
     * ---------------------------------------------------------------------------*/

    wap.bind.deletecol = function (containerId) {

        containerId = containerId || "list-container";

        var row = 0;
        var deleteList = [];
        var deleteCells = [];


        $("#" + containerId).find("tr").each(function () {

            if (row == 0) {
                $(this).find("th").each(function () {

                    var $data = $(this).find(".wap-bind-deletecol").first();

                    if ($data.data("delete") == "delete") {
                        deleteList.push(true);
                        deleteCells.push(this);
                    } else {
                        deleteList.push(false);
                        alignList.push($data.data("align"));
                    }

                });
            } else {

                var $row = $(this).find("td");
                if (deleteList.lenth == $row.length) {
                    var col = 0;
                    $row.each(function () {
                        if (deleteList[i]) {
                            deleteCells.push(this);
                        }
                        col++;
                    });
                }
            }
            row++;
        });


        $.each(deleteCells, function (index, target) {
            $(this).remove();
        });
    }


    /**
     *
     * グリッド初期化
     * ---------------------------------------------------------------------------*/

    wap.bind.grid = function (options  , containerId ) {

        containerId = containerId || "list-container";

        //並び替えリストの作成
        var alignList = [];
        $("#" + containerId).find("tr").first().find("th").each(function () {

            var $data = $(this).find("div").first();
            var align = $data.data("align") || "left";
            alignList.push( align );
        });

        //データ部にIDを付加
        $("#" + containerId).find("table").first().attr("id", containerId + "-data");
 
        options = $.extend( {
            srcType: "dom",
            srcData: containerId + "-data",
            allowGridResize: true,
            allowColumnResize: true,
            allowClientSideSorting: false,
            allowSelections: true,
            allowMultipleSelections: true,
            //showSelectionColumn: true,
            colBGColors: ["#F5F5F5"],
            fixedCols: 1,
            colAlign : alignList , 
            onLoad: function () {
                $("#" + containerId).css("visibility", "visible");
                wap.bind.sortbtn();
            }
        }, options || {} );


        var myGrid = new Grid(containerId , options);
    }

    /**
     *
     * グリッド内リンクセルのクリックイベント　フック
     * ---------------------------------------------------------------------------*/

    wap.bind.gridlink = function (name, callback) {

        var cellcnt = 0;
        var cnt = 0;
        $(".wap-bind-gridlink").each(function () {
            cellcnt++;

            if ($(this).attr("href") == "#" + name) {
                cnt++;
                $(this).click(function (e) {
                    e.preventDefault();
                    var key = $(this).attr("value");
                    callback(key);
                });
            }
        });

        if (cellcnt > 0 && cnt == 0) {

            //console.error("wap.bind.gridlink : カラム名　" + name + " のセルが見つかりません");
        }

    }



})(wap || (wap = {}));



 


