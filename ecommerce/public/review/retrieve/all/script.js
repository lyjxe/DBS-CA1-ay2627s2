const dateLabel = (value) => new Date(value).toLocaleString();

const loadComments = async (review, list) => {
  const data = await reviewApi(`/api/comment/review/${review.id}`);
  list.replaceChildren();
  if (data.comments.length === 0) {
    list.appendChild(makeReviewElement("li", "No comments yet.", "muted"));
    return;
  }

  data.comments.forEach((comment) => {
    const item = document.createElement("li");
    item.appendChild(makeReviewElement("span", comment.commentText));
    if (String(comment.memberId) === localStorage.getItem("memberId")) {
      const remove = document.createElement("button");
      remove.type = "button";
      remove.className = "danger";
      remove.textContent = "Delete";
      remove.addEventListener("click", async () => {
        try {
          await reviewApi(`/api/comment/delete/${comment.id}`, { method: "DELETE" });
          await loadComments(review, list);
          setReviewMessage("Comment deleted.");
        } catch (err) {
          setReviewMessage(err.message, true);
        }
      });
      item.appendChild(remove);
    }
    list.appendChild(item);
  });
};

const makeReviewCard = async (review) => {
  const card = document.createElement("article");
  card.className = "review-card";
  const heading = document.createElement("div");
  heading.className = "review-title";
  heading.appendChild(makeReviewElement(
    "h2",
    `${review.productName || `Product ${review.productId}`} · ${review.rating} / 5 stars`
  ));
  heading.appendChild(makeReviewElement("span", `Updated ${dateLabel(review.updatedAt)}`, "muted"));
  card.appendChild(heading);
  card.appendChild(makeReviewElement("p", review.reviewText, "review-text"));

  const actions = document.createElement("div");
  actions.className = "actions";
  const edit = document.createElement("a");
  edit.className = "button";
  edit.href = `/review/update?id=${encodeURIComponent(review.id)}`;
  edit.textContent = "Edit";
  const remove = document.createElement("a");
  remove.className = "button danger";
  remove.href = `/review/delete?id=${encodeURIComponent(review.id)}`;
  remove.textContent = "Delete";
  actions.append(edit, remove);
  card.appendChild(actions);

  card.appendChild(makeReviewElement("h3", "Comments"));
  const list = document.createElement("ul");
  list.className = "comment-list";
  card.appendChild(list);
  try {
    await loadComments(review, list);
  } catch (err) {
    list.appendChild(makeReviewElement("li", err.message, "muted"));
  }

  const form = document.createElement("form");
  const label = makeReviewElement("label", "Add a comment");
  const input = document.createElement("textarea");
  input.required = true;
  input.maxLength = 2000;
  input.setAttribute("aria-label", "Comment text");
  const submit = document.createElement("button");
  submit.type = "submit";
  submit.textContent = "Post comment";
  form.append(label, input, submit);
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    submit.disabled = true;
    try {
      await reviewApi("/api/comment/create", {
        method: "POST",
        body: JSON.stringify({ reviewId: review.id, commentText: input.value }),
      });
      input.value = "";
      await loadComments(review, list);
      setReviewMessage("Comment posted.");
    } catch (err) {
      setReviewMessage(err.message, true);
    } finally {
      submit.disabled = false;
    }
  });
  card.appendChild(form);
  return card;
};

document.addEventListener("DOMContentLoaded", async () => {
  const container = document.getElementById("reviews");
  try {
    const data = await reviewApi("/api/review/retrieve/all");
    if (data.reviews.length === 0) {
      container.appendChild(makeReviewElement("p", "You have not written any reviews yet.", "empty"));
      return;
    }
    for (const review of data.reviews) {
      container.appendChild(await makeReviewCard(review));
    }
  } catch (err) {
    setReviewMessage(err.message, true);
  }
});
