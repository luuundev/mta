function updateInventory(data) {
    let container = document.getElementById("items")
    container.innerHTML = ""

    for (let item in data) {
        let div = document.createElement("div")
        div.style.color = "white"
        div.innerText = item + " x" + data[item]

        container.appendChild(div)
    }
}
