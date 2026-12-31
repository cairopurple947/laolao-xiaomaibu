extends RefCounted
# An item's identity and icon never change. Only its current typing word rotates.
var data=JSON.parse_string(FileAccess.get_file_as_string('res://游戏流程/第5天/客栈/inn_words.json'))
var hands=[]
var shown=[]
var code=[]
var spoken=[]
var history=[]
func _init():
 for group in data.sets:
  hands.append([]);shown.append('');code.append('');spoken.append('');history.append([])
 for i in hands.size():advance(i)
func advance(i):
 var deck=hands[i]
 if deck.is_empty():
  deck.append_array(data.sets[i]);deck.shuffle()
  if deck.back().get_slice(' ',0)==shown[i]:deck.push_front(deck.pop_back())
 var row=deck.pop_back();var pos=row.find(' ')
 shown[i]=row.left(pos);spoken[i]=row.substr(pos+1);code[i]=spoken[i].replace(' ','')
 history[i].append(code[i])
func cast(index):return data.cast[data.visits[index]]
