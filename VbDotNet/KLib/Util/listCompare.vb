Namespace Util

    ''' <summary>
    ''' 比較した結果の状態を表す列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Enum listCompareState
        both   '両方にあり
        former '前者にのみあり
        latter '後者にのみあり
    End Enum

    ''' <summary>
    ''' コレクションを比較するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class listCompare

        ''' <summary>
        ''' String型の二つのコレクションを比較
        ''' </summary>
        ''' <param name="list1"></param>
        ''' <param name="list2"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetDifference(ByVal list1 As List(Of String), ByVal list2 As List(Of String)) As List(Of ComparePair)

            Dim newList As New List(Of ComparePair)
            Dim rtnList As New List(Of ComparePair)
            Dim ComparePair As ComparePair = Nothing

            'リスト１のアイテムを調べる
            For i As Integer = 0 To list1.Count - 1

                If list2.Contains(list1(i)) Then
                    'リスト２の中に有り
                    ComparePair = New ComparePair(listCompareState.both, list1(i).ToString())
                    newList.Add(ComparePair)

                Else
                    'リスト２の中に無し
                    ComparePair = New ComparePair(listCompareState.former, list1(i).ToString())
                    newList.Add(ComparePair)

                End If

            Next

            'リスト２のアイテムを調べる
            For i As Integer = 0 To list2.Count - 1

                If Not list1.Contains(list2(i)) Then
                    'リスト１に無し
                    ComparePair = New ComparePair(listCompareState.latter, list2(i).ToString())
                    newList.Add(ComparePair)
                End If

            Next

            '重複を削除する
            Dim cnt As Integer = 0

            For i As Integer = 0 To newList.Count - 1
                For j As Integer = 0 To newList.Count - 1
                    If newList(i).Value.Equals(newList(j).Value) Then

                        cnt += 1

                        If cnt > 1 Then
                            newList(j).Value = "false"
                        End If

                    End If
                Next

                cnt = 0
            Next

            For i As Integer = 0 To newList.Count - 1
                If Not newList(i).Value.Equals("false") Then
                    rtnList.Add(newList(i))
                End If
            Next

#If DEBUG Then
            Console.WriteLine()
            For i As Integer = 0 To rtnList.Count - 1
                Console.WriteLine(rtnList(i).State & ":" & rtnList(i).Value)
            Next
#End If

            Return rtnList

        End Function

    End Class

    ''' <summary>
    ''' 
    ''' </summary>
    ''' <remarks></remarks>
    Public Class ComparePair

        Private _State As listCompareState
        Private _Value As String = String.Empty

        Public Sub New(ByVal State As listCompareState, ByVal Value As String)
            _Value = Value
            _State = State
        End Sub

        Public Property Value() As String
            Get
                Return _Value
            End Get

            Set(ByVal value As String)
                _Value = value
            End Set
        End Property

        Public Property State() As listCompareState
            Get
                Return _State
            End Get

            Set(ByVal value As listCompareState)
                _State = value
            End Set
        End Property

        Public Overrides Function ToString() As String
            Return _Value
        End Function

    End Class

End Namespace
