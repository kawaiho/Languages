Namespace DebugUtil

    ''' <summary>
    ''' データの作成
    ''' </summary>
    ''' <remarks></remarks>
    Public Class MakeData

#Region "ランダムなデータを作成"

        ''' <summary>
        ''' Integer型のランダムな配列を作成する
        ''' </summary>
        ''' <param name="IsRepeate">重複を許すかどうか</param>
        ''' <param name="len">配列の長さ</param>
        ''' <returns>Integer型の配列</returns>
        ''' <remarks>重複を含めない場合は、配列の長さ - 1 を最大値とする（でないと時間がかかってしまう為）</remarks>
        Public Overloads Shared Function RondomInt(ByVal IsRepeate As Boolean, ByVal len As Integer) As Integer()

            Dim arr(len - 1) As Integer
            Dim a As New List(Of Integer)
            Dim ram As New Random
            Dim nowVal, nowInd As Integer

            If IsRepeate Then
                '重複ありの場合

                For i As Integer = 0 To len - 1
                    arr(i) = ram.Next()
                Next

            Else
                '重複なしの場合

                'まず昇順に並んだリストを作成する(配列はRemoveがないので使用しない)
                For i As Integer = 0 To len - 1
                    a.Add(i)
                Next

                '昇順リストからランダムに抜き出して配列に代入
                For i As Integer = 0 To len - 1
                    nowInd = ram.Next(0, a.Count - 1)
                    nowVal = a(nowInd)
                    arr(i) = nowVal
                    a.Remove(nowVal)
                Next

            End If

            Return arr

        End Function

        ''' <summary>
        ''' Integer型のランダムな配列を作成する
        ''' </summary>
        ''' <param name="IsRepeate">重複を許すかどうか</param>
        ''' <param name="sta">開始数値</param>
        ''' <param name="stp">終了数値</param>
        ''' <returns>Integer型の配列</returns>
        ''' <remarks>重複を含めない場合は、配列の長さ = (終了数値 - 開始数値 + 1)</remarks>
        Public Overloads Shared Function RondomInt(ByVal IsRepeate As Boolean, ByVal sta As Integer, ByVal stp As Integer) As Integer()

            Dim a As New List(Of Integer)
            Dim ram As New Random
            Dim s, nowVal, nowInd As Integer
            Dim length As Integer = stp - sta + 1
            Dim arr(length - 1) As Integer

            If IsRepeate Then
                '重複ありの場合

                For i As Integer = 0 To length - 1
                    arr(i) = ram.Next(sta, stp)
                Next

            Else
                '重複なしの場合

                'まず昇順に並んだリストを作成する(配列はRemoveがないので使用しない)
                For s = sta To stp
                    a.Add(s)
                Next

                '昇順リストからランダムに抜き出して配列に代入
                For i As Integer = 0 To length - 1
                    nowInd = ram.Next(0, a.Count - 1)
                    nowVal = a(nowInd)
                    arr(i) = nowVal
                    a.Remove(nowVal)
                Next

            End If

            Return arr

        End Function

#End Region

#Region "System.Data"

        ''' <summary>
        ''' データテーブルを作成する
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTable() As DataTable

            Dim dt As New DataTable
            dt.Columns.Add("ナンバー")
            dt.Columns.Add("苗字")
            dt.Columns.Add("名前")

            For i As Integer = 0 To 99
                Dim row As DataRow = dt.NewRow
                row("ナンバー") = i
                row("苗字") = "山田" & i
                row("名前") = "太郎" & i

                dt.Rows.Add(row)
            Next

            Return dt

        End Function

        ''' <summary>
        ''' データテーブルを作成する
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTable10() As DataTable

            Dim dt As New DataTable
            dt.Columns.Add("ナンバー")
            dt.Columns.Add("苗字")
            dt.Columns.Add("名前")

            For i As Integer = 1 To 10
                Dim row As DataRow = dt.NewRow
                row("ナンバー") = i
                row("苗字") = "山田" & i
                row("名前") = "太郎" & i

                dt.Rows.Add(row)
            Next

            Return dt

        End Function

        ''' <summary>
        ''' データテーブルを作成する
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTable20() As DataTable

            Dim dt As New DataTable
            dt.Columns.Add("ナンバー")
            dt.Columns.Add("苗字")
            dt.Columns.Add("名前")

            For i As Integer = 11 To 20
                Dim row As DataRow = dt.NewRow
                row("ナンバー") = i
                row("苗字") = "山田" & i
                row("名前") = "太郎" & i

                dt.Rows.Add(row)
            Next

            Return dt

        End Function

        ''' <summary>
        ''' データテーブルを作成する
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTable_varType() As DataTable

            Dim dt As New DataTable
            Dim row As DataRow

            Dim colBol As New System.Data.DataColumn
            colBol.DataType = GetType(System.Boolean)
            colBol.ColumnName = "ブール型"

            Dim colDate As New System.Data.DataColumn
            colDate.DataType = GetType(System.DateTime)
            colDate.ColumnName = "日付"

            dt.Columns.Add("数字")
            dt.Columns.Add("マイナス数字")
            dt.Columns.Add("小数")
            dt.Columns.Add("文字型数字")
            dt.Columns.Add("文字型")
            dt.Columns.Add(colDate)
            dt.Columns.Add(colBol)
            dt.Columns.Add("郵便番号")

            For i As Integer = 1 To 10
                row = dt.NewRow
                row("数字") = 123456890
                row("マイナス数字") = -1234567890
                row("小数") = 0.123456789
                row("文字型数字") = "1234567890"
                row("文字型") = "山田太郎" & i.ToString
                row("日付") = Now
                row("ブール型") = True
                row("郵便番号") = "1234567"

                dt.Rows.Add(row)
            Next

            '
            row = dt.NewRow
            row("数字") = Nothing
            row("マイナス数字") = Nothing
            row("小数") = Nothing
            row("文字型数字") = Nothing
            row("文字型") = Nothing
            'エラーが発生する
            'row("日付") = Nothing
            'row("ブール型") = Nothing
            row("郵便番号") = Nothing

            dt.Rows.Add(row)

            row = dt.NewRow
            dt.Rows.Add(row)

            Return dt

        End Function

        ''' <summary>
        ''' データテーブルを作成する
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTableForComboBox() As DataTable

            Dim dt As New DataTable
            Dim dc As DataColumn
            dc = New DataColumn("ValueMember", GetType(String))
            dt.Columns.Add(dc)
            dc = New DataColumn("DisplayMember", GetType(String))
            dt.Columns.Add(dc)

            For i As Integer = 1 To 5
                Dim row As DataRow = dt.NewRow
                row("ValueMember") = i * 10
                row("DisplayMember") = "山田" & i

                dt.Rows.Add(row)
            Next

            Return dt

        End Function


        ''' <summary>
        ''' データテーブルを作成する２
        ''' </summary>
        ''' <returns>データテーブル</returns>
        ''' <remarks></remarks>
        Public Shared Function DataTableRandom() As DataTable

            Dim dt As New DataTable
            dt.Columns.Add("NO")
            dt.Columns.Add("ALP")
            dt.Columns.Add("HIRAGANA")

            Dim row As DataRow = dt.NewRow
            row("NO") = 1
            row("ALP") = "A"
            row("HIRAGANA") = "あ"
            dt.Rows.Add(row)

            Dim row2 As DataRow = dt.NewRow
            row2("NO") = 1
            row2("ALP") = "B"
            row2("HIRAGANA") = "あ"
            dt.Rows.Add(row2)

            Dim row3 As DataRow = dt.NewRow
            row3("NO") = 2
            row3("ALP") = "C"
            row3("HIRAGANA") = "あ"
            dt.Rows.Add(row3)

            Return dt

        End Function

        ''' <summary>
        ''' データセットを作成する
        ''' </summary>
        ''' <returns>データセット</returns>
        ''' <remarks></remarks>
        Public Shared Function DataSet() As DataSet

            Dim ds As New DataSet
            Dim dt1 As New DataTable
            Dim dt2 As New DataTable
            Dim r As DataRow

            '▼データテーブル1
            dt1.TableName = "テーブル１"
            dt1.Columns.Add("教科")
            dt1.Columns.Add("英名")

            '▼データロウ
            r = dt1.NewRow
            r("教科") = "国語"
            r("英名") = "Japanese"
            dt1.Rows.Add(r)

            r = dt1.NewRow
            r("教科") = "数学"
            r("英名") = "Math"
            dt1.Rows.Add(r)

            '▼データテーブル2
            dt2.TableName = "テーブル２"
            dt2.Columns.Add("教科")
            dt2.Columns.Add("点数")

            '▼データロウ
            r = dt2.NewRow
            r("教科") = "国語"
            r("点数") = 100
            dt2.Rows.Add(r)

            r = dt2.NewRow
            r("教科") = "数学"
            r("点数") = 80
            dt2.Rows.Add(r)

            '▼データセット
            ds.Tables.Add(dt1)
            ds.Tables.Add(dt2)

            Return ds

        End Function

#End Region

#Region "Collections"

        ''' <summary>
        ''' ArrayListを作成する
        ''' </summary>
        ''' <returns>ArrayList</returns>
        ''' <remarks></remarks>
        Public Shared Function ArrayList() As ArrayList

            '型は指定不可
            'キー無し
            'インデックス有り

            Dim ar As New ArrayList
            ar.Add("国語")
            ar.Add("英語")
            ar.Add("数学")
            ar.Add(400)

            Return ar

        End Function

        ''' <summary>
        ''' ArrayListを作成する２
        ''' </summary>
        ''' <returns>ArrayList</returns>
        ''' <remarks></remarks>
        Public Shared Function ArrayList2() As ArrayList

            '型は指定不可
            'キー無し
            'インデックス有り

            Dim ar As New ArrayList
            Dim line As New ArrayList
            line.Add("国語")
            line.Add("英語")
            line.Add("数学")
            ar.Add(line.Clone)
            line.Clear()
            line.Add("50")
            line.Add("80")
            line.Add("90")
            ar.Add(line.Clone)
            line.Clear()
            line.Add("60")
            line.Add("70")
            line.Add("100")
            ar.Add(line.Clone)
            line.Clear()

            Return ar

        End Function

        ''' <summary>
        ''' Hashtableを作成する
        ''' </summary>
        ''' <returns>Hashtable</returns>
        ''' <remarks></remarks>
        Public Shared Function Hashtable() As Hashtable

            '型は指定不可
            'キー有り
            'インデックス無し

            Dim ar As New Hashtable
            ar.Add("japanese", "国語")
            ar.Add("english", "英語")
            ar.Add(300, 999)

            Return ar

        End Function

        ''' <summary>
        ''' Dictionary(Of String, String)を作成する
        ''' </summary>
        ''' <returns>Dictionary(Of String, String)</returns>
        ''' <remarks></remarks>
        Public Shared Function Dictionary_SS() As Dictionary(Of String, String)

            'Dictionaryに関して

            '型は指定可
            'キー有り
            'インデックス無し

            Dim ar As New Dictionary(Of String, String)
            ar.Add("japanese", "国語")
            ar.Add("english", "英語")
            ar.Add("math", "数学")

            Return ar

        End Function

        ''' <summary>
        ''' Dictionary(Of Integer, String)を作成する
        ''' </summary>
        ''' <returns>Dictionary(Of Integer, String)</returns>
        ''' <remarks></remarks>
        Public Shared Function Dictionary_IS() As Dictionary(Of Integer, String)

            Dim ar As New Dictionary(Of Integer, String)
            ar.Add(1, "国語")
            ar.Add(2, "英語")
            ar.Add(3, "数学")

            Return ar

        End Function

        ''' <summary>
        ''' Dictionary(Of Integer, Dictionary(Of String, String)を作成する
        ''' </summary>
        ''' <returns>Dictionary(Of Integer, Dictionary(Of String, String)</returns>
        ''' <remarks></remarks>
        Public Shared Function Dictionary_ItoSS() As Dictionary(Of Integer, Dictionary(Of String, String))

            Dim csvList As New Dictionary(Of Integer, Dictionary(Of String, String))
            Dim line As Dictionary(Of String, String)

            line = New Dictionary(Of String, String)
            line.Add("col1", "エラー1")
            line.Add("col2", "taro1")
            csvList.Add(1, line)
            line = New Dictionary(Of String, String)
            line.Add("col1", "エラー2")
            line.Add("col2", "taro2")
            csvList.Add(2, line)

            Return csvList

        End Function

        ''' <summary>
        ''' List(Of String)を作成する
        ''' </summary>
        ''' <returns>List(Of String)</returns>
        ''' <remarks></remarks>
        Public Shared Function List_S() As List(Of String)

            'Listに関して

            '型は指定可
            'キーなし
            'インデックス有り

            Dim ar As New List(Of String)
            ar.Add("国語")
            ar.Add("英語")
            ar.Add("数学")

            Return ar

        End Function

        ''' <summary>
        ''' List(Of List(Of String)を作成する
        ''' </summary>
        ''' <returns>List(Of List(Of String)</returns>
        ''' <remarks></remarks>
        Public Shared Function ListofList() As List(Of List(Of String))

            Dim ar As New List(Of List(Of String))
            Dim addList As List(Of String)

            addList = New List(Of String)
            addList.Add("国語")
            addList.Add("英語")
            addList.Add("数学")
            ar.Add(addList)

            addList = New List(Of String)
            addList.Add("こくご")
            addList.Add("えいご")
            addList.Add("すうがく")
            ar.Add(addList)

            Return ar

        End Function

#End Region

#Region "配列"

        ''' <summary>
        ''' アルファベットの配列を作成する
        ''' </summary>
        ''' <returns>Stringの配列</returns>
        ''' <remarks></remarks>
        Public Overloads Shared Function ArrAlp() As String()

            Dim arr(999999) As String

            For i As Integer = 0 To 99999
                arr(0 + i * 10) = "j"
                arr(1 + i * 10) = "i"
                arr(2 + i * 10) = "h"
                arr(3 + i * 10) = "g"
                arr(4 + i * 10) = "f"
                arr(5 + i * 10) = "e"
                arr(6 + i * 10) = "d"
                arr(7 + i * 10) = "c"
                arr(8 + i * 10) = "b"
                arr(9 + i * 10) = "a"
            Next

            Return arr

        End Function

        ''' <summary>
        ''' Integerの配列を作成する
        ''' </summary>
        ''' <returns>Integerの配列</returns>
        ''' <remarks></remarks>
        Public Shared Function ArrInt() As Integer()

            Dim arr(9) As Integer
            For i As Integer = 0 To arr.Length - 1
                arr(i) = i
            Next

            Return arr

        End Function

        ''' <summary>
        ''' Stringの配列を作成する
        ''' </summary>
        ''' <returns>Stringの配列</returns>
        ''' <remarks></remarks>
        Public Shared Function ArrStr() As String()

            Dim arr(9) As String

            arr(0) = "a"
            arr(1) = "b"
            arr(2) = "c"
            arr(3) = "d"
            arr(4) = "e"
            arr(5) = "f"
            arr(6) = "g"
            arr(7) = "h"
            arr(8) = "i"
            arr(9) = "j"

            Return arr

        End Function

        ''' <summary>
        ''' Integerの２次元配列を作成する
        ''' </summary>
        ''' <returns>Integerの２次元配列</returns>
        ''' <remarks></remarks>
        Public Shared Function Arr2Int() As Integer(,)

            Dim arr(1, 2) As Integer

            For i As Integer = 0 To UBound(arr, 1)
                For j As Integer = 0 To UBound(arr, 2)
                    arr(i, j) = i + j * 10
                Next
            Next

            Return arr

        End Function

        ''' <summary>
        ''' Stringの２次元配列を作成する
        ''' </summary>
        ''' <returns>Stringの２次元配列</returns>
        ''' <remarks></remarks>
        Public Shared Function Arr2Str() As String(,)

            Dim arr(1, 2) As String

            arr(0, 0) = "a"
            arr(0, 1) = "b"
            arr(0, 2) = "c"
            arr(1, 0) = "A"
            arr(1, 1) = "B"
            arr(1, 2) = "C"

            Return arr

        End Function

#End Region

    End Class

End Namespace
