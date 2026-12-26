const dateLabel = (value) => new Date(value).toLocaleString();

const loadComments = async (review, list) => {
  await loadCommentTree(review.id, list, review.memberId);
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
  card.appendChild(makeReviewElement(
    "p",
    "As the review author, reply to another member's comment.",
    "muted"
  ));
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
