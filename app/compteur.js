function updateCounter() {
    const done = tasks.filter(function (task) {
        return task.done;
    }).length;
    document.getElementById("counter").textContent = tasks.length + " tâche(s) · " + done + " terminée(s)";
}
