Imports System.Data.SqlClient
Imports System.Text

Namespace Meta

    Public Class SQLServerStoredInfo

#Region "変数"

        Private Const OUT_EXTENSION As String = "sql"
        'データベース接続文字
        Private _DbConnection As String = String.Empty
        '出力先
        Private _OutputPath As String = String.Empty
        '出力方法
        Private _OutputWay As 出力方法 = 出力方法.コンソール
        'データアクセスクラス
        Private _DB As DB.SQLSeverUtil

#End Region

#Region "列挙型"

        Enum 出力方法
            ファイル
            コンソール
        End Enum

#End Region

        'コンストラクタ
        Public Sub New(ByVal dbConnection As String, ByVal outputPath As String, ByVal outputWay As 出力方法)
            _DB = New DB.SQLSeverUtil(dbConnection)
            _DbConnection = dbConnection
            _OutputPath = outputPath
            _OutputWay = outputWay
        End Sub

        'メイン処理
        Public Sub MainRun()

            Try
                '出力先のディレクトリ・サブディレクトリを削除
                Dim dir As New FileUtil.Directory
                dir.Delete(_OutputPath, True)

                'フォルダの作成
                dir.Create(_OutputPath)

                'データ取得
                Dim db As New DAデータベース情報(_DB)
                Dim dt As DataTable = db.GetStoredInfo()

                'データ加工
                Dim tempData As New FileUtil.DefFileOutputSimple
                Dim listInfo As New List(Of FileUtil.DefFileOutputSimple)

                Dim listObj As New List(Of String)
                Dim text As New StringBuilder
                Dim name As String = String.Empty
                Dim lastIndex As Integer = dt.Rows.Count - 1

                For i As Integer = 0 To dt.Rows.Count - 1

                    'textが4000バイト超えた場合、次の行に格納されている為、以下のようにしている
                    tempData.FileName = dt.Rows(i).Item("name").ToString
                    text.Append(dt.Rows(i).Item("text").ToString)

                    '同じオブジェクト名の最後の場合
                    If i = lastIndex OrElse _
                     Not tempData.FileName.Equals(dt.Rows(i + 1).Item("name").ToString) Then

                        tempData.Content = text.ToString
                        listInfo.Add(tempData)

                        tempData = New FileUtil.DefFileOutputSimple
                        text.Length = 0

                    End If

                Next

                'データ出力
                If _OutputWay = 出力方法.コンソール Then

                    For Each def As FileUtil.DefFileOutputSimple In listInfo
                        Console.WriteLine("--------------------------------------------------")
                        Console.WriteLine(def.FileName)
                        Console.WriteLine(def.Content)
                        Console.WriteLine("--------------------------------------------------")
                    Next

                ElseIf _OutputWay = 出力方法.ファイル Then
                    Dim fileIO As New FileUtil.FileIO
                    fileIO.OutputToFile(listInfo, _OutputPath, OUT_EXTENSION)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

    End Class

End Namespace
