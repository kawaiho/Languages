Option Strict Off

Namespace Util

    ''' <summary>
    ''' データを扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class DataUtil

        Private _ConsoleOuts As Boolean = False
        WriteOnly Property ConsoleOuts() As Boolean
            Set(ByVal value As Boolean)
                _ConsoleOuts = value
            End Set
        End Property

#Region "System.Data"

        ''' <summary>
        ''' データテーブルを指定列で並べ替えて返す
        ''' </summary>
        ''' <param name="dt"></param>
        ''' <param name="sortColumnName"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetSortedDataTable(ByVal dt As DataTable, ByVal sortColumnName As String) As DataTable

            Dim newDt As DataTable = dt.Clone
            Dim dv As New DataView(dt)
            dv.Sort = sortColumnName

            For Each drv As DataRowView In dv
                newDt.ImportRow(drv.Row)
            Next

            Return newDt

        End Function

        ''' <summary>
        ''' 指定範囲のデータテーブルを抽出する
        ''' </summary>
        ''' <param name="dt">抜き出し対象のデータテーブル</param>
        ''' <param name="beginRowNo">開始行№, 先頭行は "1" でなく "0"</param>
        ''' <param name="endRowNo">終了行№、最後までにしたい場合はnothingを指定する</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetSpecifiedRangeDataTable(ByVal dt As DataTable, ByVal beginRowNo As Integer, ByVal endRowNo As Nullable(Of Integer)) As DataTable

            Dim newDt As New DataTable
            newDt = dt.Clone
            Dim endRowNo2 As Integer

            If endRowNo.HasValue Then
                endRowNo2 = endRowNo
            Else
                '指定なし（nothing）の場合、最終行
                endRowNo2 = dt.Rows.Count - 1
            End If

            For i As Integer = 0 To dt.Rows.Count - 1
                If i >= beginRowNo AndAlso i <= endRowNo2 Then
                    newDt.ImportRow(dt.Rows(i))
                End If
            Next

            Return newDt

        End Function

        Public Function GetMergeDataTable(ByVal dt1 As DataTable, ByVal dt2 As DataTable) As DataTable

            Try
                Dim newDt As DataTable = dt1.Clone

                newDt.Merge(dt1)
                newDt.Merge(dt2)

                Return newDt

            Catch ex As Exception
                Throw ex
            End Try

        End Function

#End Region

#Region "オブジェクトにデータをセットする"

        ''' <summary>
        ''' String型の変数に代入する（Nullの場合は空文字）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As String)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = ""
                Else
                    toObj = fromObj.ToString
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' DateTime型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As DateTime, ByVal defDate As DateTime)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    'Nothingにすると'0001/01/01 0:00:00'が挿入されて、Insert時にエラーが発生するのでNG
                    'toObj = Nothing

                    toObj = defDate
                Else
                    toObj = CType(fromObj, Date)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' Decimal型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As Decimal)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = Nothing
                Else
                    toObj = CType(fromObj, Decimal)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' Double型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As Double)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = Nothing
                Else
                    toObj = CType(fromObj, Double)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' Int16型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As Int16)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = Nothing
                Else
                    toObj = CType(fromObj, Int16)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' Int32型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As Int32)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = Nothing
                Else
                    toObj = CType(fromObj, Int32)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' Int64型の変数に代入する（Nullの場合はNothing）
        ''' </summary>
        ''' <param name="fromObj">データテーブルのアイテム</param>
        ''' <param name="toObj">挿入先の変数</param>
        ''' <remarks></remarks>
        Public Sub SetDataValue(ByVal fromObj As Object, ByRef toObj As Int64)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    toObj = Nothing
                Else
                    toObj = CType(fromObj, Int64)
                End If

                If _ConsoleOuts Then
                    DisplayValue(fromObj, toObj)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

#End Region

        ''' <summary>
        ''' デバッグ用
        ''' </summary>
        ''' <param name="fromObj"></param>
        ''' <param name="toObj"></param>
        ''' <remarks></remarks>
        Private Sub DisplayValue(ByVal fromObj As Object, ByRef toObj As Object)

            Try
                If (TypeOf fromObj Is DBNull) Or (fromObj Is Nothing) Then
                    Console.WriteLine("nothing" & ":" & toObj.ToString)
                Else
                    Console.WriteLine(fromObj.ToString & ":" & toObj.ToString)
                End If

            Catch ex As Exception
                Console.WriteLine("NG")
            End Try
        End Sub

    End Class

End Namespace
