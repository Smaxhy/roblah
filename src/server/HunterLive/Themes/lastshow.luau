-- THE LAST SHOW (S): the Night Carnival (Themes/carnival) on the night its host sits down to watch.
return function(K)
	return (require(script.Parent:WaitForChild("carnival")) :: any)(K, true)
end
