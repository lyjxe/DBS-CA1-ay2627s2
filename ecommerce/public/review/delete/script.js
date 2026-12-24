document.addEventListener("DOMContentLoaded", async () => {
  const reviewId = new URLSearchParams(window.location.search).get("id");
  const button = document.getElementById("deleteButton");
  if (!reviewId || !/^\d+$/.test(reviewId)) {
    setReviewMessage("Choose a review from My reviews to delete it.", true);
    return;
  }

  try {
    const data = await reviewApi("/api/review/retrieve/all");
    const review = data.reviews.find((item) => String(item.id) === reviewId);
    if (!review) {
      setReviewMessage("Review not found.", true);
      return;
    }
    document.getElementById("reviewSummary").textContent =
      `Delete your ${review.rating}-star review: “${review.reviewText}”`;
    button.disabled = false;
  } catch (err) {
    setReviewMessage(err.message, true);
    return;
  }

  button.addEventListener("click", async () => {
    button.disabled = true;
    try {
      await reviewApi(`/api/review/delete/${reviewId}`, { method: "DELETE" });
      window.location.href = "/review/retrieve/all";
    } catch (err) {
      setReviewMessage(err.message, true);
      button.disabled = false;
    }
  });
});
