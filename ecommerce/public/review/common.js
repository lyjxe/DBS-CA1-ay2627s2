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

const loadCommentTree = async (reviewId, list, reviewAuthorId = null) => {
  const data = await reviewApi(`/api/comment/review/${reviewId}`);
  list.replaceChildren();
  if (data.comments.length === 0) {
    list.appendChild(makeReviewElement("li", "No comments yet.", "muted"));
    return;
  }

  const childrenByParent = new Map();
  data.comments.forEach((comment) => {
    const parentKey = comment.parentCommentId == null ? "root" : String(comment.parentCommentId);
    const siblings = childrenByParent.get(parentKey) || [];
    siblings.push(comment);
    childrenByParent.set(parentKey, siblings);
  });

  const renderBranch = (parentId, parentList) => {
    const parentKey = parentId == null ? "root" : String(parentId);
    (childrenByParent.get(parentKey) || []).forEach((comment) => {
      const item = document.createElement("li");
      item.appendChild(makeReviewElement("span", `${comment.memberUsername || `Member ${comment.memberId}`}: ${comment.commentText}`));

      const actions = document.createElement("div");
      actions.className = "actions";
      const isReviewAuthor = String(reviewAuthorId) === localStorage.getItem("memberId");
      const canReply = !isReviewAuthor || String(comment.memberId) !== localStorage.getItem("memberId");
      let replyForm = null;
      if (canReply) {
        const replyButton = document.createElement("button");
        replyButton.type = "button";
        replyButton.className = "secondary";
        replyButton.textContent = "Reply";
        replyForm = document.createElement("form");
        replyForm.hidden = true;
        const replyText = document.createElement("textarea");
        replyText.required = true;
        replyText.maxLength = 2000;
        replyText.setAttribute("aria-label", "Reply text");
        const submitReply = document.createElement("button");
        submitReply.type = "submit";
        submitReply.textContent = "Post reply";
        replyForm.append(replyText, submitReply);
        replyButton.addEventListener("click", () => {
          replyForm.hidden = !replyForm.hidden;
          if (!replyForm.hidden) replyText.focus();
        });
        replyForm.addEventListener("submit", async (event) => {
          event.preventDefault();
          submitReply.disabled = true;
          try {
            await reviewApi("/api/comment/create", {
              method: "POST",
              body: JSON.stringify({
                reviewId,
                parentCommentId: comment.id,
                commentText: replyText.value,
              }),
            });
            await loadCommentTree(reviewId, list, reviewAuthorId);
          } catch (error) {
            setReviewMessage(error.message, true);
            submitReply.disabled = false;
          }
        });
        actions.append(replyButton);
      }

      if (String(comment.memberId) === localStorage.getItem("memberId")) {
        const remove = document.createElement("button");
        remove.type = "button";
        remove.className = "danger";
        remove.textContent = "Delete";
        remove.addEventListener("click", async () => {
          try {
            await reviewApi(`/api/comment/delete/${comment.id}`, { method: "DELETE" });
            await loadCommentTree(reviewId, list, reviewAuthorId);
          } catch (error) {
            setReviewMessage(error.message, true);
          }
        });
        actions.appendChild(remove);
      }

      item.appendChild(actions);
      if (replyForm) item.appendChild(replyForm);
      const replies = childrenByParent.get(String(comment.id));
      if (replies && replies.length) {
        const nestedList = document.createElement("ul");
        item.appendChild(nestedList);
        renderBranch(comment.id, nestedList);
      }
      parentList.appendChild(item);
    });
  };

  renderBranch(null, list);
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
