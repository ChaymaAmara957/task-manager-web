let tasks = [];

const form = document.getElementById("task-form");
const input = document.getElementById("task-input");
const list = document.getElementById("task-list");
const emptyMessage = document.getElementById("empty-message");

function render() {
    list.innerHTML = "";

    tasks.forEach(function (task, index) {
        const li = document.createElement("li");
        if (task.done) {
            li.classList.add("done");
        }

        const span = document.createElement("span");
        span.textContent = task.title;

        const doneButton = document.createElement("button");
        doneButton.textContent = task.done ? "Annuler" : "Terminer";
        doneButton.className = "btn-done";
        doneButton.onclick = function () {
            tasks[index].done = !tasks[index].done;
            render();
        };

        const deleteButton = document.createElement("button");
        deleteButton.textContent = "Supprimer";
        deleteButton.className = "btn-delete";
        deleteButton.onclick = function () {
            tasks.splice(index, 1);
            render();
        };

        const actions = document.createElement("div");
        actions.appendChild(doneButton);
        actions.appendChild(deleteButton);

        li.appendChild(span);
        li.appendChild(actions);
        list.appendChild(li);
    });

    emptyMessage.style.display = tasks.length === 0 ? "block" : "none";
    updateCounter();
}

form.addEventListener("submit", function (event) {
    event.preventDefault();
    const title = input.value.trim();
    if (title !== "") {
        tasks.push({ title: title, done: false });
        input.value = "";
        render();
    }
});

render();
