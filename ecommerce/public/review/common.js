const reviewApi = async (path, options = {}) => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    throw new Error("Please sign in to continue.");
  }

  const response = await fetch(path, {
    ...options,
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
      ...(options.headers || {}),
    },
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok || !data.success) {
    throw new Error(data.message || "The request could not be completed.");
  }
  return data;
};

const setReviewMessage = (message, isError = false) => {
  const element = document.getElementById("message");
  if (!element) return;
  element.textContent = message;
  element.className = `message ${isError ? "error" : "success"}`;
};

const makeReviewElement = (tag, text, className) => {
  const element = document.createElement(tag);
  element.textContent = text;
  if (className) element.className = className;
  return element;
};

document.addEventListener("DOMContentLoaded", () => {
  const username = localStorage.getItem("username");
  const name = document.getElementById("navUsername");
  if (name) name.textContent = username || "Member";
});

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}
