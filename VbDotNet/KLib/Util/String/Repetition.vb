Namespace Util.String

    ''' <summary>
    ''' コレクションや配列の重複を取り扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Repetition

#Region "重複を削除して返す"

        ''' <summary>
        ''' 重複を削除して返す
        ''' </summary>
        ''' <param name="arr">文字列型の配列</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Overloads Function Remove(ByVal arr() As String) As String()

            Dim newArr() As String

            Try
                Dim list As New List(Of String)
                Dim newList As List(Of String)

                For Each field As String In arr
                    list.Add(field)
                Next

                newList = Remove(list)
                ReDim newArr(newList.Count - 1)

                For i As Integer = 0 To newList.Count - 1
                    newArr(i) = newList(i)
                Next

            Catch ex As Exception
                Throw ex
            End Try

            Return newArr

        End Function

        ''' <summary>
        ''' 重複を削除して返す
        ''' </summary>
        ''' <param name="oldList">文字列型のジェネリックリスト</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Overloads Function Remove(ByVal oldList As List(Of String)) As List(Of String)

            Dim newList As New List(Of String)

            Try
                For Each field As String In oldList
                    If Not (newList.IndexOf(field) >= 0) Then
                        newList.Add(field)
                    End If
                Next

            Catch ex As Exception
                Throw ex
            End Try

            Return newList

        End Function

        ''' <summary>
        ''' 重複を削除して返す
        ''' </summary>
        ''' <param name="oldList">ディクショナリ（数値型、文字列型）</param>
        ''' <returns></returns>
        ''' <remarks>キーは 1 から振り直される</remarks>
        Public Overloads Function Remove(ByVal oldList As Dictionary(Of Integer, String)) As Dictionary(Of Integer, String)

            Dim arrOldList As New List(Of String)
            Dim arrNewList As New List(Of String)
            Dim keyPair As System.Collections.Generic.KeyValuePair(Of Integer, String)
            Dim newList As New Dictionary(Of Integer, String)
            Dim i As Integer = 1

            Try

                For Each keyPair In oldList
                    arrOldList.Add(keyPair.Value)
                Next

                For Each field As String In arrOldList

                    If Not (arrNewList.IndexOf(field) >= 0) Then
                        arrNewList.Add(field)
                        newList.Add(i, field)
                        i += 1
                    End If
                Next

            Catch ex As Exception
                Throw ex
            End Try

            Return newList

        End Function

#End Region

#Region "重複をリネームして返す"

        ''' <summary>
        ''' 重複をリネームして返す
        ''' </summary>
        ''' <param name="list"></param>
        ''' <param name="strTail">重複している文字列の末尾につける文字列</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function Rename(ByVal list As List(Of String), ByVal strTail As String) As List(Of String)

            Dim newList As New List(Of String)
            Dim col As String = String.Empty

            '列名を追加
            For Each s As String In list
                col = RenameTarget(newList, s, "_")
                newList.Add(col)
            Next

            Return newList

        End Function

        '再帰関数
        ' ⇒ むやみに使われないように private にしておく
        Private Function RenameTarget(ByVal list As List(Of String), ByRef target As String, ByVal strTail As String) As String

            If list.LastIndexOf(target) <> -1 Then
                target = target & "_"
                RenameTarget(list, target, strTail)
            End If

            Return target

        End Function

        ''' <summary>
        ''' 同じ名前には末尾にカッコ付きの連番を付加する
        ''' </summary>
        ''' <param name="list">対象</param>
        ''' <param name="addsOne">(1)をつけるかどうか</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function RenameToSeqNo(ByVal list As List(Of String), ByVal addsOne As Boolean) As List(Of String)

            Dim newList As New List(Of String)
            Dim tmpList As New Dictionary(Of String, Integer)
            Dim cnt As Integer

            'まずは、(文字列,件数) のリストを作成する
            For Each s As String In list

                If Not tmpList.ContainsKey(s) Then

                    For i As Integer = 0 To list.Count - 1
                        If s.Equals(list(i)) Then
                            cnt += 1
                        End If
                    Next

                    tmpList.Add(s, cnt)
                    cnt = 0

                End If
            Next

            'リターン用のリストを作成する
            For Each pair As Generic.KeyValuePair(Of String, Integer) In tmpList
                If pair.Value = 1 Then
                    newList.Add(pair.Key)
                Else
                    For i As Integer = 1 To pair.Value
                        If i = 1 And (Not addsOne) Then
                            newList.Add(pair.Key)
                        Else
                            newList.Add(pair.Key & "(" & i & ")")
                        End If
                    Next
                End If
            Next

            Return newList

        End Function

#End Region

    End Class

End Namespace
